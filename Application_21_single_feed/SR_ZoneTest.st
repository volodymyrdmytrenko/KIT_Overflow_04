PROGRAM SR_ZoneTest
VAR
	Zone : FB_ConvZoneDiag;
	
    xResetEncoderFaults : BOOL;
	AccumulationMode : BOOL := TRUE;
    xInfeedSensor : BOOL;
	OwnSensor : BOOL;
    NextReady : BOOL := TRUE;

    EncoderPulse : BOOL;
    ResetEncoderFault : BOOL;


END_VAR

    Zone(
        AccumulationEnabled := AccumulationMode,
    
        Enable         := TRUE,
        ManualMode     := FALSE,
        UpstreamSensor := xInfeedSensor,
        OwnSensor      := OwnSensor,
        NextReady      := NextReady,
    
    	
        SleepTime := T#10S,
        StepTime  := T#2S,
    
        EncoderPulse      := FALSE,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := T#3S,
        EncoderStableRunTime     := T#10S,
        EncoderMeasurementTime   := T#5S,
        NominalSpeed_mps         := 2.0,
        MinSpeedRatio      := 0.70,
        DistancePerPulse_m := 1.0,
    
        StopOnEncoderFault := FALSE
    );
END_PROGRAM
