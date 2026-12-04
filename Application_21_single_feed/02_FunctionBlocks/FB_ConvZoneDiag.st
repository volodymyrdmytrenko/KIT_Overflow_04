FUNCTION_BLOCK FB_ConvZoneDiag
VAR_INPUT
    AccumulationEnabled : BOOL := TRUE;

    // TRUE вибирає FB_ConvSingleFeedControl замість звичайного керування.
    SingleFeedEnabled : BOOL := FALSE;

    // Використовується лише в режимі поштучної подачі. Для Zone20 -> Zone21 встановити TRUE і підключити
    // DownstreamSensor до кінцевого датчика Zone21.
    TrackDownstreamCycle : BOOL := FALSE;
    DownstreamSensor     : BOOL := FALSE;

    // Загальний дозвіл автоматичної роботи лінії.
    Enable : BOOL;

    // Індивідуальний ручний режим цієї зони. У Manual автоматична команда
    // вимикається, Ready = FALSE, а сусідні зони продовжують працювати незалежно.
    ManualMode : BOOL := FALSE;

    UpstreamSensor : BOOL;
    OwnSensor      : BOOL;
    NextReady      : BOOL;

    SleepTime : TIME := T#20s;
    StepTime  : TIME := T#500ms;

    // Дозвіл енкодерної діагностики саме для цієї зони.
    // Для Zone21 у поточній конфігурації встановлюється FALSE, оскільки енкодера немає.
    EncoderEnabled : BOOL := TRUE;

    EncoderPulse      : BOOL;
    ResetEncoderFault : BOOL;

    // Якщо при активній команді руху енкодер не дає нового імпульсу
    // протягом цього часу, формується помилка факту руху.
    EncoderNoMotionTimeout : TIME := T#3s;

    // Контроль швидкості починається тільки після цього часу
    // БЕЗПЕРЕРВНОЇ роботи конвеєра.
    EncoderStableRunTime : TIME := T#10s;

    // Тривалість одного вікна вимірювання швидкості.
    EncoderMeasurementTime : TIME := T#5s;

    NominalSpeed_mps   : LREAL := 2.2;
    MinSpeedRatio      : LREAL := 0.70;
    DistancePerPulse_m : LREAL := 1.0;

    StopOnEncoderFault : BOOL := TRUE;
END_VAR

VAR_OUTPUT
    // Команда, сформована FB керування до блокування за енкодером.
    DriveRequest : BOOL;

    // Фактична команда на вихід двигуна.
    ConvDrive : BOOL;

    // Ready блокується при ManualMode та при зафіксованій помилці енкодера.
    Ready : BOOL;

    State : E_ZoneState;

    // Дійсні тільки в режимі SingleFeedEnabled.
    ReleaseDone       : BOOL;
    Releasing         : BOOL;
    WaitingDownstream : BOOL;

    // Енкодерна діагностика.
    EncoderMonitoring   : BOOL;
    EncoderSpeedValid   : BOOL;
    EncoderConfigError  : BOOL;
    EncoderNoMotionFault : BOOL;
    EncoderSpeedFault    : BOOL;
    EncoderRawFault     : BOOL;
    EncoderFault        : BOOL;

    EncoderMinAllowedSpeed_mps : LREAL;
    EncoderContinuousRunTime   : TIME;
    EncoderTimeSincePulse      : TIME;
    EncoderMeasurementElapsed  : TIME;
    EncoderFrequency_Hz        : LREAL;
    EncoderSpeed_mps           : LREAL;
    EncoderPulseCount          : UDINT;
    EncoderMeasurementPulseCount : UDINT;
END_VAR

VAR
    Control       : FB_ConvControl;
    SingleControl : FB_ConvSingleFeedControl;
    Encoder       : FB_EncoderRuntimeMonitor;
END_VAR

    Control(
        AccumulationEnabled := AccumulationEnabled,
        Enable              := Enable AND NOT SingleFeedEnabled,
        ManualMode          := ManualMode,
        UpstreamSensor      := UpstreamSensor,
        OwnSensor           := OwnSensor,
        NextReady           := NextReady,
        SleepTime           := SleepTime,
        StepTime            := StepTime
    );


    SingleControl(
        Enable               := Enable AND SingleFeedEnabled,
        ManualMode           := ManualMode,
        UpstreamSensor       := UpstreamSensor,
        OwnSensor            := OwnSensor,
        NextReady            := NextReady,
        TrackDownstreamCycle := TrackDownstreamCycle,
        DownstreamSensor     := DownstreamSensor,
        SleepTime            := SleepTime
    );


    IF SingleFeedEnabled THEN
        DriveRequest := SingleControl.ConvDrive;
        State := SingleControl.State;

        ReleaseDone := SingleControl.ReleaseDone;
        Releasing := SingleControl.Releasing;
        WaitingDownstream := SingleControl.WaitingDownstream;
    ELSE
        DriveRequest := Control.ConvDrive;
        State := Control.State;

        ReleaseDone := FALSE;
        Releasing := FALSE;
        WaitingDownstream := FALSE;
    END_IF;


    Encoder(
        // У ручному режимі автоматичну енкодерну діагностику вимикаємо, оскільки
        // швидкість і напрямок можуть задаватися вручну та не відповідати Auto-налаштуванням.
        // EncoderEnabled дозволяє повністю вимкнути діагностику для зон без енкодера.
        Enable               := Enable AND NOT ManualMode AND EncoderEnabled,
        DriveRequest         := DriveRequest,
        Pulse                := EncoderPulse,
        ResetFault           := ResetEncoderFault,
        NoMotionTimeout      := EncoderNoMotionTimeout,
        StableRunTime        := EncoderStableRunTime,
        MeasurementTime      := EncoderMeasurementTime,
        NominalSpeed_mps     := NominalSpeed_mps,
        MinSpeedRatio        := MinSpeedRatio,
        DistancePerPulse_m   := DistancePerPulse_m,
        LatchFault           := TRUE
    );


    EncoderMonitoring := Encoder.Monitoring;
    EncoderSpeedValid := Encoder.SpeedValid;
    EncoderConfigError := Encoder.ConfigError;
    EncoderNoMotionFault := Encoder.NoMotionFault;
    EncoderSpeedFault := Encoder.SpeedFault;
    EncoderRawFault := Encoder.RawFault;
    EncoderFault := Encoder.Fault;

    EncoderMinAllowedSpeed_mps := Encoder.MinAllowedSpeed_mps;
    EncoderContinuousRunTime := Encoder.ContinuousRunTime;
    EncoderTimeSincePulse := Encoder.TimeSincePulse;
    EncoderMeasurementElapsed := Encoder.MeasurementElapsed;
    EncoderFrequency_Hz := Encoder.Frequency_Hz;
    EncoderSpeed_mps := Encoder.Speed_mps;
    EncoderPulseCount := Encoder.PulseCount;
    EncoderMeasurementPulseCount := Encoder.MeasurementPulseCount;


    IF SingleFeedEnabled THEN
        Ready := SingleControl.Ready AND NOT EncoderFault;
    ELSE
        Ready := Control.Ready AND NOT EncoderFault;
    END_IF;


    IF StopOnEncoderFault THEN
        ConvDrive := DriveRequest AND NOT EncoderFault;
    ELSE
        ConvDrive := DriveRequest;
    END_IF;
