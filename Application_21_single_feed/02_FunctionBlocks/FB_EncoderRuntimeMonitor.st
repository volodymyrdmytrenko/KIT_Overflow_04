FUNCTION_BLOCK FB_EncoderRuntimeMonitor

VAR_INPUT
    Enable       : BOOL;
    DriveRequest : BOOL;
    Pulse        : BOOL;

    ResetFault : BOOL;

    // Накопичений час увімкнення двигуна, дозволений для розгону конвеєра.
    // Імпульси, отримані в цей період, НЕ скасовують затримку запуску.
    StartDelay : TIME := T#3s;

    // Параметри конвеєра та енкодера.
    NominalSpeed_mps   : LREAL := 2.2;
    MinSpeedRatio      : LREAL := 0.70;
    DistancePerPulse_m : LREAL := 1.0;

    LatchFault : BOOL := TRUE;
END_VAR


VAR_OUTPUT
    PulseEdge : BOOL;

    Monitoring : BOOL;
    SpeedValid : BOOL;

    ConfigError : BOOL;
    RawFault    : BOOL;
    Fault       : BOOL;
    Healthy     : BOOL;

    MinAllowedSpeed_mps : LREAL;
    MaxPulseGap          : TIME;

    RunTimeSincePulse : TIME;
    LastRunTimePeriod : TIME;

    Frequency_Hz : LREAL;
    Speed_mps    : LREAL;

    PulseCount : UDINT;
END_VAR


VAR
    PulseTrig : R_TRIG;

    TickInitialized : BOOL;
    HavePulse       : BOOL;
    HavePeriod      : BOOL;

    NowMs       : UDINT;
    PreviousMs  : UDINT;
    CycleMs     : UDINT;

    // Сумарний запитаний час роботи двигуна від останнього імпульсу енкодера.
    // Використовується для розрахунку швидкості.
    RunSincePulseMs : UDINT;

    LastPeriodMs : UDINT;

    // Накопичений запитаний час роботи двигуна від запуску/скидання контролю.
    // Використовується лише для затримки запуску.
    RunSinceStartMs : UDINT;

    // Час роботи, що використовується для фактичного контролю низької швидкості.
    // Цей лічильник запускається лише ПІСЛЯ завершення StartDelay.
    MonitorSincePulseMs : UDINT;

    StartupComplete : BOOL;

    StartDelayMs : UDINT;
    MaxGapMs     : UDINT;

    GapCalculationMs : LREAL;

    TimeoutDetected : BOOL;
END_VAR



    //======================================================
    // Монотонна база часу
    //======================================================
    
    // Монотонний мілісекундний відлік від запуску контролера.
    NowMs := TIME_TO_UDINT(TIME());
    
    IF NOT TickInitialized THEN
    
        PreviousMs := NowMs;
        CycleMs := UDINT#0;
        TickInitialized := TRUE;
    
    ELSE
    
        CycleMs := F_DeltaMs(
            NowMs  := NowMs,
            ThenMs := PreviousMs
        );
    
        PreviousMs := NowMs;
    
    END_IF;
    
    
    //======================================================
    // Фронт імпульсу енкодера
    //======================================================
    
    PulseTrig(CLK := Pulse);
    
    PulseEdge :=
        PulseTrig.Q
        AND Enable;
    
    
    //======================================================
    // Перевірка конфігурації
    //======================================================
    
    ConfigError :=
        (StartDelay < T#0ms)
        OR (NominalSpeed_mps <= 0.0)
        OR (MinSpeedRatio <= 0.0)
        OR (MinSpeedRatio > 1.0)
        OR (DistancePerPulse_m <= 0.0);
    
    
    //======================================================
    // Розрахунок параметрів контролю
    //======================================================
    
    IF NOT ConfigError THEN
    
        MinAllowedSpeed_mps :=
            NominalSpeed_mps
            * MinSpeedRatio;
    
    
        // Один імпульс енкодера відповідає DistancePerPulse_m.
        //
        // Максимально допустимий час роботи двигуна між двома імпульсами:
        //
        // t = відстань / мінімально допустима швидкість
    
        GapCalculationMs :=
            1000.0
            * DistancePerPulse_m
            / MinAllowedSpeed_mps;
    
    
        // +1 мс запобігає надмірно жорсткому порогу,
        // спричиненому перетворенням у цілі мілісекунди.
        MaxGapMs :=
            LREAL_TO_UDINT(
                GapCalculationMs + 1.0
            );
    
    
        MaxPulseGap :=
            UDINT_TO_TIME(MaxGapMs);
    
    
        StartDelayMs :=
            TIME_TO_UDINT(StartDelay);
    
    ELSE
    
        MinAllowedSpeed_mps := 0.0;
    
        MaxGapMs := UDINT#0;
        MaxPulseGap := T#0ms;
    
        StartDelayMs := UDINT#0;
    
    END_IF;
    
    
    //======================================================
    // Скидання
    //======================================================
    
    IF ResetFault THEN
    
        Fault := FALSE;
    
        HavePulse := FALSE;
        HavePeriod := FALSE;
    
        RunSincePulseMs := UDINT#0;
        LastPeriodMs := UDINT#0;
    
        RunSinceStartMs := UDINT#0;
        MonitorSincePulseMs := UDINT#0;
    
        StartupComplete := FALSE;
    
        RunTimeSincePulse := T#0ms;
        LastRunTimePeriod := T#0ms;
    
        Frequency_Hz := 0.0;
        Speed_mps := 0.0;
    
        SpeedValid := FALSE;
    
        PulseCount := UDINT#0;
    
    END_IF;
    
    
    //======================================================
    // Вимкнено
    //======================================================
    
    IF NOT Enable THEN
    
        // Не накопичувати час зупинки.
        //
        // Зафіксований Fault зберігається до ResetFault.
    
        HavePulse := FALSE;
        HavePeriod := FALSE;
    
        RunSincePulseMs := UDINT#0;
        LastPeriodMs := UDINT#0;
    
        RunSinceStartMs := UDINT#0;
        MonitorSincePulseMs := UDINT#0;
    
        StartupComplete := FALSE;
    
        RunTimeSincePulse := T#0ms;
        LastRunTimePeriod := T#0ms;
    
        Frequency_Hz := 0.0;
        Speed_mps := 0.0;
    
        SpeedValid := FALSE;
    
        PulseCount := UDINT#0;
    
    
    //======================================================
    // Увімкнено
    //======================================================
    
    ELSE
    
        //--------------------------------------------------
        // Затримка запуску
        //--------------------------------------------------
    
        IF NOT ConfigError
           AND NOT ResetFault
           AND NOT StartupComplete THEN
    
            // StartDelay = 0 означає негайний запуск контролю.
            IF StartDelayMs = UDINT#0 THEN
    
                StartupComplete := TRUE;
    
                // Контроль починається з нуля.
                MonitorSincePulseMs := UDINT#0;
    
            ELSIF DriveRequest THEN
    
                // ВАЖЛИВО:
                // До затримки запуску зараховується лише фактичний запитаний час роботи
                // конвеєра.
                //
                // Паузи накопичення не витрачають StartDelay.
    
                RunSinceStartMs :=
                    RunSinceStartMs
                    + CycleMs;
    
    
                IF RunSinceStartMs >= StartDelayMs THEN
    
                    StartupComplete := TRUE;
    
                    // Почати фактичний контроль низької швидкості
                    // саме з цього моменту.
                    //
                    // Паузи між імпульсами, що виникли під час розгону,
                    // НЕ повинні формувати помилку одразу після
                    // завершення StartDelay.
    
                    MonitorSincePulseMs := UDINT#0;
    
                END_IF;
    
            END_IF;
    
        END_IF;
    
    
        //--------------------------------------------------
        // Накопичення часу роботи двигуна
        //--------------------------------------------------
    
        IF DriveRequest
           AND NOT ResetFault THEN
    
    
            //----------------------------------------------
            // Час роботи від останнього імпульсу
            //
            // Використовується для розрахунку частоти/швидкості.
            //----------------------------------------------
    
            RunSincePulseMs :=
                RunSincePulseMs
                + CycleMs;
    
    
            //----------------------------------------------
            // Контроль часу роботи після розгону
            //----------------------------------------------
    
            IF StartupComplete THEN
    
                MonitorSincePulseMs :=
                    MonitorSincePulseMs
                    + CycleMs;
    
            END_IF;
    
        END_IF;
    
    
        //--------------------------------------------------
        // Імпульс енкодера
        //--------------------------------------------------
    
        IF PulseEdge
           AND NOT ResetFault THEN
    
    
            //----------------------------------------------
            // Розрахунок періоду та швидкості
            //----------------------------------------------
    
            IF HavePulse
               AND (RunSincePulseMs > UDINT#0) THEN
    
                LastPeriodMs :=
                    RunSincePulseMs;
    
    
                LastRunTimePeriod :=
                    UDINT_TO_TIME(
                        LastPeriodMs
                    );
    
    
                Frequency_Hz :=
                    1000.0
                    / UDINT_TO_LREAL(
                        LastPeriodMs
                    );
    
    
                Speed_mps :=
                    Frequency_Hz
                    * DistancePerPulse_m;
    
    
                HavePeriod := TRUE;
    
            END_IF;
    
    
            //----------------------------------------------
            // Імпульс стає новою опорною точкою
            //----------------------------------------------
    
            HavePulse := TRUE;
    
            RunSincePulseMs := UDINT#0;
    
    
            // ВАЖЛИВО:
            //
            // Під час StartDelay це скидання не впливає на
            // контроль помилки, оскільки сторожовий контроль ще не
            // запущений.
            //
            // Після StartDelay кожен імпульс перезапускає
            // контроль низької швидкості.
    
            IF StartupComplete THEN
    
                MonitorSincePulseMs := UDINT#0;
    
            END_IF;
    
    
            PulseCount :=
                PulseCount
                + UDINT#1;
    
        END_IF;
    
    
        RunTimeSincePulse :=
            UDINT_TO_TIME(
                RunSincePulseMs
            );
    
    END_IF;
    
    
    //======================================================
    // Тайм-аут низької швидкості
    //======================================================
    
    // StartDelay і MaxPulseGap тепер незалежні.
    //
    // Під час запуску:
    //     помилка низької швидкості не формується.
    //
    // Після запуску:
    //     кожен імпульс енкодера має надходити в межах MaxPulseGap
    //     накопиченого часу роботи за DriveRequest.
    //
    // Періоди вимкнення конвеєра не збільшують значення сторожового контролю.
    
    TimeoutDetected :=
        Enable
        AND NOT ConfigError
        AND StartupComplete
        AND (MonitorSincePulseMs > UDINT#0)
        AND (MonitorSincePulseMs >= MaxGapMs);
    
    
    //======================================================
    // Необроблена помилка
    //======================================================
    
    RawFault :=
        Enable
        AND (
            ConfigError
            OR TimeoutDetected
        );
    
    
    //======================================================
    // Стан контролю
    //======================================================
    
    // Monitoring означає, що затримка запуску завершена
    // і фактичний контроль низької швидкості активний.
    
    Monitoring :=
        Enable
        AND StartupComplete
        AND (
            DriveRequest
            OR (MonitorSincePulseMs > UDINT#0)
        );
    
    
    //======================================================
    // Достовірність швидкості
    //======================================================
    
    SpeedValid :=
        HavePeriod
        AND NOT TimeoutDetected
        AND NOT ConfigError;
    
    
    //======================================================
    // Фіксація помилки
    //======================================================
    
    IF LatchFault THEN
    
        IF RawFault THEN
    
            Fault := TRUE;
    
        END_IF;
    
    ELSE
    
        Fault := RawFault;
    
    END_IF;
    
    
    //======================================================
    // Справність
    //======================================================
    
    Healthy :=
        Enable
        AND NOT Fault;
