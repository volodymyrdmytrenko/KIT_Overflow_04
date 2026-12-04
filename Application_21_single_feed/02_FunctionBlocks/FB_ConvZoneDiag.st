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

    EncoderPulse      : BOOL;
    ResetEncoderFault : BOOL;

    EncoderStartDelay : TIME := T#3s;

    NominalSpeed_mps   : LREAL := 2.2;
    MinSpeedRatio      : LREAL := 0.70;
    DistancePerPulse_m : LREAL := 1.0;

    StopOnEncoderFault : BOOL := TRUE;
END_VAR

VAR_OUTPUT
    // Команда, сформована FB_ConvControl до блокування за енкодером.
    DriveRequest : BOOL;

    // Фактична команда на вихід двигуна.
    ConvDrive : BOOL;

    // Ready блокується при ManualMode та при зафіксованій помилці енкодера.
    Ready : BOOL;

    State : E_ZoneState;

    // Дійсно в режимі SingleFeedEnabled.
    ReleaseDone      : BOOL;
    Releasing        : BOOL;
    WaitingDownstream : BOOL;

    EncoderMonitoring : BOOL;
    EncoderSpeedValid : BOOL;
    EncoderConfigError : BOOL;
    EncoderRawFault : BOOL;
    EncoderFault : BOOL;

    EncoderMinAllowedSpeed_mps : LREAL;
    EncoderMaxPulseGap : TIME;
    EncoderRunTimeSincePulse : TIME;
    EncoderFrequency_Hz : LREAL;
    EncoderSpeed_mps : LREAL;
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
        Enable             := Enable AND NOT ManualMode,
        DriveRequest       := DriveRequest,
        Pulse              := EncoderPulse,
        ResetFault         := ResetEncoderFault,
        StartDelay         := EncoderStartDelay,
        NominalSpeed_mps   := NominalSpeed_mps,
        MinSpeedRatio      := MinSpeedRatio,
        DistancePerPulse_m := DistancePerPulse_m,
        LatchFault         := TRUE
    );
    
    
    EncoderMonitoring := Encoder.Monitoring;
    EncoderSpeedValid := Encoder.SpeedValid;
    EncoderConfigError := Encoder.ConfigError;
    EncoderRawFault := Encoder.RawFault;
    EncoderFault := Encoder.Fault;
    
    EncoderMinAllowedSpeed_mps := Encoder.MinAllowedSpeed_mps;
    EncoderMaxPulseGap := Encoder.MaxPulseGap;
    EncoderRunTimeSincePulse := Encoder.RunTimeSincePulse;
    EncoderFrequency_Hz := Encoder.Frequency_Hz;
    EncoderSpeed_mps := Encoder.Speed_mps;
    
    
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
