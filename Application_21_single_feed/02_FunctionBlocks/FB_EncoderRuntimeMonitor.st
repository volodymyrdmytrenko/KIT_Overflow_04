FUNCTION_BLOCK FB_EncoderRuntimeMonitor

VAR_INPUT
    Enable       : BOOL;
    DriveRequest : BOOL;
    Pulse        : BOOL;

    ResetFault : BOOL;

    // Якщо двигуну дана команда рухатися, але протягом цього часу
    // не отримано жодного нового імульсу енкодера, формується помилка руху.
    // Ця перевірка працює незалежно від контролю швидкості.
    NoMotionTimeout : TIME := T#3s;

    // Контроль швидкості дозволяється тільки після цього часу
    // БЕЗПЕРЕРВНОГО руху конвеєра. Будь-яка зупинка скидає відлік.
    StableRunTime : TIME := T#10s;

    // Тривалість одного вікна вимірювання швидкості після завершення StableRunTime.
    // Після кожного завершеного вікна формується нове значення Speed_mps,
    // після чого автоматично починається наступне вікно.
    MeasurementTime : TIME := T#5s;

    // Параметри конвеєра та енкодера.
    NominalSpeed_mps   : LREAL := 2.2;
    MinSpeedRatio      : LREAL := 0.70;
    DistancePerPulse_m : LREAL := 1.0;

    LatchFault : BOOL := TRUE;
END_VAR


VAR_OUTPUT
    // Одноцикловий імпульс по наростаючому фронту входу Pulse
    // під час запитаної роботи двигуна.
    PulseEdge : BOOL;

    // TRUE після завершення StableRunTime, коли активні послідовні
    // вікна вимірювання швидкості.
    Monitoring : BOOL;

    // TRUE після завершення хоча б одного повного вікна вимірювання
    // в поточному безперервному циклі руху.
    SpeedValid : BOOL;

    ConfigError  : BOOL;
    NoMotionFault : BOOL;
    SpeedFault    : BOOL;
    RawFault      : BOOL;
    Fault         : BOOL;
    Healthy       : BOOL;

    MinAllowedSpeed_mps : LREAL;

    // Діагностичні значення часу.
    ContinuousRunTime : TIME;
    TimeSincePulse    : TIME;
    MeasurementElapsed : TIME;

    // Останнє завершене вимірювання швидкості.
    Frequency_Hz : LREAL;
    Speed_mps    : LREAL;

    // Кількість імпульсів у поточному безперервному циклі руху
    // та у поточному вікні вимірювання.
    PulseCount            : UDINT;
    MeasurementPulseCount : UDINT;
END_VAR


VAR
    PulseTrig : R_TRIG;

    TickInitialized : BOOL;

    NowMs      : UDINT;
    PreviousMs : UDINT;
    CycleMs    : UDINT;

    ContinuousRunMs : UDINT;
    SincePulseMs     : UDINT;
    MeasurementMs    : UDINT;

    NoMotionTimeoutMs : UDINT;
    StableRunTimeMs   : UDINT;
    MeasurementTimeMs : UDINT;

    MonitoringStarted : BOOL;

    MeasuredFrequency_Hz : LREAL;
    MeasuredSpeed_mps    : LREAL;
END_VAR


    //=============================================================================
    // Монотонна база часу
    //=============================================================================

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


    //=============================================================================
    // Фронт імпульсу енкодера
    //=============================================================================

    PulseTrig(CLK := Pulse);

    PulseEdge :=
        PulseTrig.Q
        AND Enable
        AND DriveRequest;


    //=============================================================================
    // Перевірка конфігурації
    //=============================================================================

    ConfigError :=
        (NoMotionTimeout <= T#0ms)
        OR (StableRunTime < T#0ms)
        OR (MeasurementTime <= T#0ms)
        OR (NominalSpeed_mps <= 0.0)
        OR (MinSpeedRatio <= 0.0)
        OR (MinSpeedRatio > 1.0)
        OR (DistancePerPulse_m <= 0.0);


    IF NOT ConfigError THEN
        NoMotionTimeoutMs := TIME_TO_UDINT(NoMotionTimeout);
        StableRunTimeMs   := TIME_TO_UDINT(StableRunTime);
        MeasurementTimeMs := TIME_TO_UDINT(MeasurementTime);

        MinAllowedSpeed_mps :=
            NominalSpeed_mps
            * MinSpeedRatio;
    ELSE
        NoMotionTimeoutMs := UDINT#0;
        StableRunTimeMs   := UDINT#0;
        MeasurementTimeMs := UDINT#0;
        MinAllowedSpeed_mps := 0.0;
    END_IF;


    //=============================================================================
    // Скидання за командою
    //=============================================================================

    IF ResetFault THEN
        Fault := FALSE;

        ContinuousRunMs := UDINT#0;
        SincePulseMs := UDINT#0;
        MeasurementMs := UDINT#0;

        MonitoringStarted := FALSE;

        ContinuousRunTime := T#0ms;
        TimeSincePulse := T#0ms;
        MeasurementElapsed := T#0ms;

        Frequency_Hz := 0.0;
        Speed_mps := 0.0;

        PulseCount := UDINT#0;
        MeasurementPulseCount := UDINT#0;

        SpeedValid := FALSE;
    END_IF;


    //=============================================================================
    // Вимкнення або зупинка конвеєра
    //=============================================================================

    IF NOT Enable OR NOT DriveRequest THEN

        // Для контролю швидкості важливий лише БЕЗПЕРЕРВНИЙ рух.
        // Тому будь-яка зупинка повністю скидає поточний цикл вимірювання.
        // Короткі окремі рухи ніколи не сумуються між собою.
        ContinuousRunMs := UDINT#0;
        SincePulseMs := UDINT#0;
        MeasurementMs := UDINT#0;

        MonitoringStarted := FALSE;

        ContinuousRunTime := T#0ms;
        TimeSincePulse := T#0ms;
        MeasurementElapsed := T#0ms;

        Frequency_Hz := 0.0;
        Speed_mps := 0.0;

        PulseCount := UDINT#0;
        MeasurementPulseCount := UDINT#0;

        SpeedValid := FALSE;

    ELSE

        //=========================================================================
        // Безперервний рух
        //=========================================================================

        IF NOT ResetFault THEN
            ContinuousRunMs := ContinuousRunMs + CycleMs;
            SincePulseMs := SincePulseMs + CycleMs;
        END_IF;


        //-------------------------------------------------------------------------
        // Імпульс енкодера
        //-------------------------------------------------------------------------

        IF PulseEdge AND NOT ResetFault THEN
            SincePulseMs := UDINT#0;
            PulseCount := PulseCount + UDINT#1;

            // Імпульси для розрахунку швидкості рахуємо тільки після того,
            // як конвеєр безперервно пропрацював StableRunTime.
            IF MonitoringStarted THEN
                MeasurementPulseCount := MeasurementPulseCount + UDINT#1;
            END_IF;
        END_IF;


        //-------------------------------------------------------------------------
        // Дозвіл контролю швидкості після тривалого безперервного руху
        //-------------------------------------------------------------------------

        IF NOT ConfigError
           AND NOT ResetFault
           AND NOT MonitoringStarted
           AND (ContinuousRunMs >= StableRunTimeMs) THEN

            MonitoringStarted := TRUE;

            // Перші StableRunTime секунд використовуються тільки як період
            // кваліфікації сталого руху. Імпульси за цей час НЕ входять
            // до розрахунку швидкості.
            MeasurementMs := UDINT#0;
            MeasurementPulseCount := UDINT#0;
            SpeedValid := FALSE;
        END_IF;


        //-------------------------------------------------------------------------
        // Віконне вимірювання швидкості
        //-------------------------------------------------------------------------

        IF MonitoringStarted
           AND NOT ConfigError
           AND NOT ResetFault THEN

            MeasurementMs := MeasurementMs + CycleMs;

            IF MeasurementMs >= MeasurementTimeMs THEN

                // Частота = кількість імпульсів / фактичний час вікна.
                // Використовуємо реальний накопичений MeasurementMs, тому
                // похибка періоду циклу PLC не накопичується між вікнами.
                MeasuredFrequency_Hz :=
                    UDINT_TO_LREAL(MeasurementPulseCount)
                    * 1000.0
                    / UDINT_TO_LREAL(MeasurementMs);

                MeasuredSpeed_mps :=
                    MeasuredFrequency_Hz
                    * DistancePerPulse_m;

                Frequency_Hz := MeasuredFrequency_Hz;
                Speed_mps := MeasuredSpeed_mps;
                SpeedValid := TRUE;

                // Початок наступного незалежного вікна вимірювання.
                MeasurementMs := UDINT#0;
                MeasurementPulseCount := UDINT#0;
            END_IF;
        END_IF;


        ContinuousRunTime := UDINT_TO_TIME(ContinuousRunMs);
        TimeSincePulse := UDINT_TO_TIME(SincePulseMs);
        MeasurementElapsed := UDINT_TO_TIME(MeasurementMs);

    END_IF;


    //=============================================================================
    // Діагностика факту руху
    //=============================================================================

    // Ця перевірка не намагається визначити швидкість. Вона лише контролює,
    // що при активній команді двигуна енкодер продовжує давати імпульси.
    NoMotionFault :=
        Enable
        AND DriveRequest
        AND NOT ConfigError
        AND (SincePulseMs >= NoMotionTimeoutMs);


    //=============================================================================
    // Діагностика швидкості
    //=============================================================================

    // Швидкість оцінюється тільки після завершення StableRunTime та хоча б
    // одного повного MeasurementTime. Якщо конвеєр зупинився раніше,
    // SpeedValid залишається FALSE і помилка швидкості не формується.
    SpeedFault :=
        Enable
        AND DriveRequest
        AND SpeedValid
        AND NOT ConfigError
        AND (Speed_mps < MinAllowedSpeed_mps);


    //=============================================================================
    // Загальна помилка
    //=============================================================================

    RawFault :=
        Enable
        AND (
            ConfigError
            OR NoMotionFault
            OR SpeedFault
        );


    Monitoring :=
        Enable
        AND DriveRequest
        AND MonitoringStarted
        AND NOT ConfigError;


    IF LatchFault THEN
        IF RawFault THEN
            Fault := TRUE;
        END_IF;
    ELSE
        Fault := RawFault;
    END_IF;


    Healthy :=
        Enable
        AND NOT Fault;
