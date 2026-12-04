PROGRAM SR_Main
// ПРОГРАМА PLC_CONVEYOR_LINE
VAR
    //-------------------------------------------------------------------------
    // Екземпляри FB зон
    //-------------------------------------------------------------------------
    Zone01 : FB_ConvZoneDiag;
    Zone02 : FB_ConvZoneDiag;
    Zone03 : FB_ConvZoneDiag;
    Zone04 : FB_ConvZoneDiag;
    Zone05 : FB_ConvZoneDiag;
    Zone06 : FB_ConvZoneDiag;
    Zone07 : FB_ConvZoneDiag;
    Zone08 : FB_ConvZoneDiag;
    Zone09 : FB_ConvZoneDiag;
    Zone10 : FB_ConvZoneDiag;
    Zone11 : FB_ConvZoneDiag;
    Zone12 : FB_ConvZoneDiag;
    Zone13 : FB_ConvZoneDiag;
    Zone14 : FB_ConvZoneDiag;
    Zone15 : FB_ConvZoneDiag;
    Zone16 : FB_ConvZoneDiag;
    Zone17 : FB_ConvZoneDiag;
    Zone18 : FB_ConvZoneDiag;
    Zone19 : FB_ConvZoneDiag;
    Zone20 : FB_ConvZoneDiag;

    // Кінцевий приводний рольган. Тут діагностика енкодера не передбачається;
    // якщо до Zone21 буде додано енкодер, використовуйте FB_ConvZoneDiag.
    Zone21 : FB_ConvSingleFeedControl;


    //-------------------------------------------------------------------------
    // Загальна команда роботи Overflow та індивідуальні ручні режими
    //-------------------------------------------------------------------------
    // Загальна команда ПУСК/СТОП автоматичної частини Overflow.
    // Вона не визначає Manual/Auto окремих конвеєрів.
    xLineRun : BOOL := FALSE;

    // Індивідуальні сигнали Manual кожного конвеєра зі щита.
    // TRUE  = цей конкретний конвеєр у ручному режимі та сигналізує NOT Ready.
    // FALSE = цей конкретний конвеєр працює в автоматичній логіці Overflow.
    xManualMode01 : BOOL := FALSE;
    xManualMode02 : BOOL := FALSE;
    xManualMode03 : BOOL := FALSE;
    xManualMode04 : BOOL := FALSE;
    xManualMode05 : BOOL := FALSE;
    xManualMode06 : BOOL := FALSE;
    xManualMode07 : BOOL := FALSE;
    xManualMode08 : BOOL := FALSE;
    xManualMode09 : BOOL := FALSE;
    xManualMode10 : BOOL := FALSE;
    xManualMode11 : BOOL := FALSE;
    xManualMode12 : BOOL := FALSE;
    xManualMode13 : BOOL := FALSE;
    xManualMode14 : BOOL := FALSE;
    xManualMode15 : BOOL := FALSE;
    xManualMode16 : BOOL := FALSE;
    xManualMode17 : BOOL := FALSE;
    xManualMode18 : BOOL := FALSE;
    xManualMode19 : BOOL := FALSE;
    xManualMode20 : BOOL := FALSE;
    xManualMode21 : BOOL := FALSE;

    xResetEncoderFaults : BOOL;

    //-------------------------------------------------------------------------
    // Обмін сигналами із сортером
    //-------------------------------------------------------------------------
    // Сортер готовий передавати посилки в Overflow.
    xSorterReadyToSend : BOOL;

    // Сортер готовий приймати посилки з кінця Overflow на повторне коло.
    xSorterReadyToReceive : BOOL;

    // Overflow готовий прийняти одну наступну посилку від сортера.
    qOverflowReadyToReceive : BOOL;

    // На кінцевому рольгані Zone21 є посилка, готова до передачі в сортер.
    qOverflowParcelReady : BOOL;

    // Фізичний датчик продукту перед Zone01.
    xInfeedSensor : BOOL;

    // Кваліфікований сигнал подачі на Zone01: посилка є на вході,
    // а сортер дозволяє передачу в Overflow.
    xInfeedQualified : BOOL;

    // Ножна педаль на Zone21. Один новий наростаючий фронт є підтвердженням
    // оператора на передачу однієї посилки, але лише якщо сортер готовий її прийняти.
    xFootPedal21 : BOOL;
    FootPedal21Trig : R_TRIG;

    // Одноцикловий дозвіл на початок видачі з Zone21. Після старту
    // FB сам утримує цикл видачі до спадного фронту xSensor21.
    xRelease21 : BOOL;


    //-------------------------------------------------------------------------
    // Фізичні датчики зон (призначити в I/O Mapping)
    //-------------------------------------------------------------------------
    xSensor01 : BOOL;
    xSensor02 : BOOL;
    xSensor03 : BOOL;
    xSensor04 : BOOL;
    xSensor05 : BOOL;
    xSensor06 : BOOL;
    xSensor07 : BOOL;
    xSensor08 : BOOL;
    xSensor09 : BOOL;
    xSensor10 : BOOL;
    xSensor11 : BOOL;
    xSensor12 : BOOL;
    xSensor13 : BOOL;
    xSensor14 : BOOL;
    xSensor15 : BOOL;
    xSensor16 : BOOL;
    xSensor17 : BOOL;
    xSensor18 : BOOL;
    xSensor19 : BOOL;
    xSensor20 : BOOL;
    xSensor21 : BOOL;


    //-------------------------------------------------------------------------
    // Входи каналу A енкодерів (призначити на TM3DI32K)
    //-------------------------------------------------------------------------
    xEncoder01 : BOOL;
    xEncoder02 : BOOL;
    xEncoder03 : BOOL;
    xEncoder04 : BOOL;
    xEncoder05 : BOOL;
    xEncoder06 : BOOL;
    xEncoder07 : BOOL;
    xEncoder08 : BOOL;
    xEncoder09 : BOOL;
    xEncoder10 : BOOL;
    xEncoder11 : BOOL;
    xEncoder12 : BOOL;
    xEncoder13 : BOOL;
    xEncoder14 : BOOL;
    xEncoder15 : BOOL;
    xEncoder16 : BOOL;
    xEncoder17 : BOOL;
    xEncoder18 : BOOL;
    xEncoder19 : BOOL;
    xEncoder20 : BOOL;


    //-------------------------------------------------------------------------
    // Фізичні виходи двигунів (призначити в I/O Mapping)
    //-------------------------------------------------------------------------
    qMotor01 : BOOL;
    qMotor02 : BOOL;
    qMotor03 : BOOL;
    qMotor04 : BOOL;
    qMotor05 : BOOL;
    qMotor06 : BOOL;
    qMotor07 : BOOL;
    qMotor08 : BOOL;
    qMotor09 : BOOL;
    qMotor10 : BOOL;
    qMotor11 : BOOL;
    qMotor12 : BOOL;
    qMotor13 : BOOL;
    qMotor14 : BOOL;
    qMotor15 : BOOL;
    qMotor16 : BOOL;
    qMotor17 : BOOL;
    qMotor18 : BOOL;
    qMotor19 : BOOL;
    qMotor20 : BOOL;
    qMotor21 : BOOL;


    //-------------------------------------------------------------------------
    // КОНФІГУРАЦІЯ МАШИНИ: режими роботи зон
    // TRUE  = покрокове накопичення
    // FALSE = режим транспортування
    //
    // За замовчуванням усі значення TRUE як безпечне початкове налаштування для пусконалагодження.
    // Перед пусконалагодженням встановіть FALSE для кожної зони, що працює лише в режимі транспортування.
    //-------------------------------------------------------------------------
    xAccumulation01 : BOOL := FALSE;
    xAccumulation02 : BOOL := FALSE;
    xAccumulation03 : BOOL := FALSE;
    xAccumulation04 : BOOL := FALSE;
    xAccumulation05 : BOOL := FALSE;
    xAccumulation06 : BOOL := FALSE;
    xAccumulation07 : BOOL := TRUE;
    xAccumulation08 : BOOL := TRUE;
    xAccumulation09 : BOOL := TRUE;
    xAccumulation10 : BOOL := TRUE;
    xAccumulation11 : BOOL := TRUE;
    xAccumulation12 : BOOL := TRUE;
    xAccumulation13 : BOOL := TRUE;
    xAccumulation14 : BOOL := TRUE;
    xAccumulation15 : BOOL := TRUE;
    xAccumulation16 : BOOL := TRUE;
    xAccumulation17 : BOOL := TRUE;
    xAccumulation18 : BOOL := TRUE;
    xAccumulation19 : BOOL := TRUE;
    // Zone20 має фіксований режим поштучної подачі, тому для неї немає
    // перемикача режиму накопичення.


    //-------------------------------------------------------------------------
    // КОНФІГУРАЦІЯ МАШИНИ: фактична номінальна швидкість стрічки кожного конвеєра
    //
    // За замовчуванням 2,2 м/с. Для відповідних зон введіть фактичні знижені швидкості
    // після першого та другого ступенів зниження.
    //-------------------------------------------------------------------------
    lrNominalSpeed01_mps : LREAL := 2.2;
    lrNominalSpeed02_mps : LREAL := 2.2;
    lrNominalSpeed03_mps : LREAL := 2.0;
    lrNominalSpeed04_mps : LREAL := 2.0;
    lrNominalSpeed05_mps : LREAL := 2.0;
    lrNominalSpeed06_mps : LREAL := 2.0;
    lrNominalSpeed07_mps : LREAL := 2.0;
    lrNominalSpeed08_mps : LREAL := 1.5;
    lrNominalSpeed09_mps : LREAL := 1.5;
    lrNominalSpeed10_mps : LREAL := 1.5;
    lrNominalSpeed11_mps : LREAL := 1.5;
    lrNominalSpeed12_mps : LREAL := 1.5;
    lrNominalSpeed13_mps : LREAL := 1.5;
    lrNominalSpeed14_mps : LREAL := 1.5;
    lrNominalSpeed15_mps : LREAL := 1.0;
    lrNominalSpeed16_mps : LREAL := 1.0;
    lrNominalSpeed17_mps : LREAL := 1.0;
    lrNominalSpeed18_mps : LREAL := 1.0;
    lrNominalSpeed19_mps : LREAL := 1.0;
    lrNominalSpeed20_mps : LREAL := 1.0;


	qAlarm01 : BOOL := FALSE;
	qAlarm02 : BOOL := FALSE;
	qAlarm03 : BOOL := FALSE;
	qAlarm04 : BOOL := FALSE;
	qAlarm05 : BOOL := FALSE;
	qAlarm06 : BOOL := FALSE;
	qAlarm07 : BOOL := FALSE;
	qAlarm08 : BOOL := FALSE;
	qAlarm09 : BOOL := FALSE;
	qAlarm10 : BOOL := FALSE;
	qAlarm11 : BOOL := FALSE;
	qAlarm12 : BOOL := FALSE;
	qAlarm13 : BOOL := FALSE;
	qAlarm14 : BOOL := FALSE;
	qAlarm15 : BOOL := FALSE;
	qAlarm16 : BOOL := FALSE;
	qAlarm17 : BOOL := FALSE;
	qAlarm18 : BOOL := FALSE;
	qAlarm19 : BOOL := FALSE;
	qAlarm20 : BOOL := FALSE;


    //-------------------------------------------------------------------------
    // Загальні налаштування часу та енкодерів
    //-------------------------------------------------------------------------
    tSleepTime : TIME := T#20s;
    tStepTime  : TIME := T#500ms;

    // Якщо при активній команді руху енкодер не дає нового імпульсу
    // довше цього часу, формується помилка факту руху.
    tEncoderNoMotionTimeout : TIME := T#3s;

    // Контроль швидкості починається тільки після 10 секунд
    // БЕЗПЕРЕРВНОЇ роботи конвеєра. Будь-яка зупинка скидає відлік.
    tEncoderStableRunTime : TIME := T#10s;

    // Швидкість обчислюється окремими 5-секундними вікнами.
    tEncoderMeasurementTime : TIME := T#5s;

    // Аварія, коли виміряна швидкість нижча за цю частку номінальної швидкості.
    lrMinSpeedRatio : LREAL := 0.70;

    // У цьому проєкті використовується механічне значення ENC-1-3-T-24.
    // Перевірте фактичну відстань, якій відповідає канал A у встановленому обладнанні.
    lrDistancePerPulse_m : LREAL := 1.0;


    //-------------------------------------------------------------------------
    // Діагностичні регістри. Біт 0 = Zone01. Біт 19 = Zone20, біт 20 = Zone21.
    // Регістри помилок енкодерів і далі використовують лише біти 0..19, оскільки Zone21 не має
    // енкодера в цій версії.
    //-------------------------------------------------------------------------
    dwEncoderFault    : DWORD;
    dwEncoderRawFault : DWORD;
    dwZoneReady       : DWORD;
    dwMotorOutput     : DWORD;

    xAnyEncoderFault : BOOL;
    xStopOnEncoderFault : BOOL := FALSE;
	
END_VAR


    //=============================================================================
    // Формування сигналів обміну
    //=============================================================================

    // Сигнал датчика входу враховується автоматикою тільки тоді, коли сортер
    // підтверджує готовність передавати посилки в Overflow.
    xInfeedQualified := xInfeedSensor AND xSorterReadyToSend;

    // Один новий фронт педалі = одна команда на видачу. Утримання педалі
    // не може автоматично видати наступну посилку.
    FootPedal21Trig(CLK := xFootPedal21);

    // Для початку автоматичної видачі з Zone21 одночасно потрібні:
    // загальний ПУСК Overflow, Auto саме для Zone21, готовність сортера
    // прийняти посилку та нове натискання педалі.
    xRelease21 := xLineRun
                  AND NOT xManualMode21
                  AND xSorterReadyToReceive
                  AND FootPedal21Trig.Q;


    //=============================================================================
    // Явні виклики зон
    //=============================================================================

    //-----------------------------------------------------------------------------
    // Зона 21 - кінцевий приводний рольган
    //
    // Рольган приймає одну коробку із Zone20, довозить її до xSensor21 і зупиняється.
    // Видача в сортер починається лише коли сортер готовий прийняти посилку
    // і оператор формує новий фронт ножної педалі. Після старту команда внутрішньо
    // фіксується, а рольган зупиняється точно по спадному фронту xSensor21.
    //-----------------------------------------------------------------------------
    Zone21(
        Enable         := xLineRun,
        ManualMode     := xManualMode21,
        UpstreamSensor := xSensor20,
        OwnSensor      := xSensor21,
        NextReady      := xRelease21,

        TrackDownstreamCycle := FALSE,
        DownstreamSensor     := FALSE,

        SleepTime := tSleepTime,

        // Zone21 у цій конфігурації не має енкодера.
        EncoderEnabled := FALSE
    );


    //-----------------------------------------------------------------------------
    // Зона 20 - поштучна подача коробок на Zone21
    //
    // Zone20 дозволено видати лише одну коробку. Після спадного фронту її кінцевого датчика
    // блок забороняє наступну видачу, доки xSensor21 спочатку не стане TRUE,
    // а потім знову FALSE (коробка доїхала до кінця Zone21 і була вивантажена).
    //-----------------------------------------------------------------------------
    Zone20(
        AccumulationEnabled := FALSE,
        SingleFeedEnabled   := TRUE,

        TrackDownstreamCycle := TRUE,
        DownstreamSensor     := xSensor21,

        Enable         := xLineRun,
        ManualMode     := xManualMode20,
        UpstreamSensor := xSensor19,
        OwnSensor      := xSensor20,
        NextReady      := Zone21.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder20,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed20_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 19
    //-----------------------------------------------------------------------------
    Zone19(
        AccumulationEnabled := xAccumulation19,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode19,
        UpstreamSensor := xSensor18,
        OwnSensor      := xSensor19,
        NextReady      := Zone20.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder19,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed19_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 18
    //-----------------------------------------------------------------------------
    Zone18(
        AccumulationEnabled := xAccumulation18,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode18,
        UpstreamSensor := xSensor17,
        OwnSensor      := xSensor18,
        NextReady      := Zone19.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder18,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed18_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 17
    //-----------------------------------------------------------------------------
    Zone17(
        AccumulationEnabled := xAccumulation17,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode17,
        UpstreamSensor := xSensor16,
        OwnSensor      := xSensor17,
        NextReady      := Zone18.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder17,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed17_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 16
    //-----------------------------------------------------------------------------
    Zone16(
        AccumulationEnabled := xAccumulation16,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode16,
        UpstreamSensor := xSensor15,
        OwnSensor      := xSensor16,
        NextReady      := Zone17.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder16,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed16_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 15
    //-----------------------------------------------------------------------------
    Zone15(
        AccumulationEnabled := xAccumulation15,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode15,
        UpstreamSensor := xSensor14,
        OwnSensor      := xSensor15,
        NextReady      := Zone16.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder15,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed15_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 14
    //-----------------------------------------------------------------------------
    Zone14(
        AccumulationEnabled := xAccumulation14,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode14,
        UpstreamSensor := xSensor13,
        OwnSensor      := xSensor14,
        NextReady      := Zone15.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder14,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed14_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 13
    //-----------------------------------------------------------------------------
    Zone13(
        AccumulationEnabled := xAccumulation13,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode13,
        UpstreamSensor := xSensor12,
        OwnSensor      := xSensor13,
        NextReady      := Zone14.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder13,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed13_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 12
    //-----------------------------------------------------------------------------
    Zone12(
        AccumulationEnabled := xAccumulation12,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode12,
        UpstreamSensor := xSensor11,
        OwnSensor      := xSensor12,
        NextReady      := Zone13.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder12,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed12_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 11
    //-----------------------------------------------------------------------------
    Zone11(
        AccumulationEnabled := xAccumulation11,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode11,
        UpstreamSensor := xSensor10,
        OwnSensor      := xSensor11,
        NextReady      := Zone12.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder11,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed11_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 10
    //-----------------------------------------------------------------------------
    Zone10(
        AccumulationEnabled := xAccumulation10,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode10,
        UpstreamSensor := xSensor09,
        OwnSensor      := xSensor10,
        NextReady      := Zone11.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder10,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed10_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 09
    //-----------------------------------------------------------------------------
    Zone09(
        AccumulationEnabled := xAccumulation09,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode09,
        UpstreamSensor := xSensor08,
        OwnSensor      := xSensor09,
        NextReady      := Zone10.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder09,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed09_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 08
    //-----------------------------------------------------------------------------
    Zone08(
        AccumulationEnabled := xAccumulation08,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode08,
        UpstreamSensor := xSensor07,
        OwnSensor      := xSensor08,
        NextReady      := Zone09.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder08,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed08_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 07
    //-----------------------------------------------------------------------------
    Zone07(
        AccumulationEnabled := xAccumulation07,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode07,
        UpstreamSensor := xSensor06,
        OwnSensor      := xSensor07,
        NextReady      := Zone08.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder07,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed07_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 06
    //-----------------------------------------------------------------------------
    Zone06(
        AccumulationEnabled := xAccumulation06,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode06,
        UpstreamSensor := xSensor05,
        OwnSensor      := xSensor06,
        NextReady      := Zone07.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder06,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed06_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 05
    //-----------------------------------------------------------------------------
    Zone05(
        AccumulationEnabled := xAccumulation05,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode05,
        UpstreamSensor := xSensor04,
        OwnSensor      := xSensor05,
        NextReady      := Zone06.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder05,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed05_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 04
    //-----------------------------------------------------------------------------
    Zone04(
        AccumulationEnabled := xAccumulation04,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode04,
        UpstreamSensor := xSensor03,
        OwnSensor      := xSensor04,
        NextReady      := Zone05.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder04,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed04_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 03
    //-----------------------------------------------------------------------------
    Zone03(
        AccumulationEnabled := xAccumulation03,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode03,
        UpstreamSensor := xSensor02,
        OwnSensor      := xSensor03,
        NextReady      := Zone04.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder03,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed03_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 02
    //-----------------------------------------------------------------------------
    Zone02(
        AccumulationEnabled := xAccumulation02,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode02,
        UpstreamSensor := xSensor01,
        OwnSensor      := xSensor02,
        NextReady      := Zone03.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder02,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed02_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //-----------------------------------------------------------------------------
    // Зона 01
    //-----------------------------------------------------------------------------
    Zone01(
        AccumulationEnabled := xAccumulation01,
    
        Enable         := xLineRun,
        ManualMode     := xManualMode01,
        UpstreamSensor := xInfeedQualified,
        OwnSensor      := xSensor01,
        NextReady      := Zone02.Ready,
    
        SleepTime := tSleepTime,
        StepTime  := tStepTime,
    
        EncoderPulse      := xEncoder01,
        ResetEncoderFault := xResetEncoderFaults,
    
        EncoderNoMotionTimeout := tEncoderNoMotionTimeout,
        EncoderStableRunTime     := tEncoderStableRunTime,
        EncoderMeasurementTime   := tEncoderMeasurementTime,
        NominalSpeed_mps         := lrNominalSpeed01_mps,
        MinSpeedRatio      := lrMinSpeedRatio,
        DistancePerPulse_m := lrDistancePerPulse_m,
    
        StopOnEncoderFault := xStopOnEncoderFault
    );
    
    
    //=============================================================================
    // Призначення автоматичних виходів двигунів
    // Якщо конкретна зона в Manual, її FB формує ConvDrive = FALSE і Ready = FALSE.
    // Ручні команди швидкості, напрямку та реверсу реалізуються окремим шаром
    // керування приводом і не входять до цієї автоматичної логіки.
    //=============================================================================
    
    qMotor01 := Zone01.ConvDrive;
    qMotor02 := Zone02.ConvDrive;
    qMotor03 := Zone03.ConvDrive;
    qMotor04 := Zone04.ConvDrive;
    qMotor05 := Zone05.ConvDrive;
    qMotor06 := Zone06.ConvDrive;
    qMotor07 := Zone07.ConvDrive;
    qMotor08 := Zone08.ConvDrive;
    qMotor09 := Zone09.ConvDrive;
    qMotor10 := Zone10.ConvDrive;
    qMotor11 := Zone11.ConvDrive;
    qMotor12 := Zone12.ConvDrive;
    qMotor13 := Zone13.ConvDrive;
    qMotor14 := Zone14.ConvDrive;
    qMotor15 := Zone15.ConvDrive;
    qMotor16 := Zone16.ConvDrive;
    qMotor17 := Zone17.ConvDrive;
    qMotor18 := Zone18.ConvDrive;
    qMotor19 := Zone19.ConvDrive;
    qMotor20 := Zone20.ConvDrive;
    qMotor21 := Zone21.ConvDrive;
    
    
    
    //=============================================================================
    // Діагностичні регістри DWORD
    //=============================================================================
    
    dwEncoderFault := DWORD#0;
    dwEncoderRawFault := DWORD#0;
    dwZoneReady := DWORD#0;
    dwMotorOutput := DWORD#0;
    
    dwEncoderFault.0 := Zone01.EncoderFault;
    dwEncoderFault.1 := Zone02.EncoderFault;
    dwEncoderFault.2 := Zone03.EncoderFault;
    dwEncoderFault.3 := Zone04.EncoderFault;
    dwEncoderFault.4 := Zone05.EncoderFault;
    dwEncoderFault.5 := Zone06.EncoderFault;
    dwEncoderFault.6 := Zone07.EncoderFault;
    dwEncoderFault.7 := Zone08.EncoderFault;
    dwEncoderFault.8 := Zone09.EncoderFault;
    dwEncoderFault.9 := Zone10.EncoderFault;
    dwEncoderFault.10 := Zone11.EncoderFault;
    dwEncoderFault.11 := Zone12.EncoderFault;
    dwEncoderFault.12 := Zone13.EncoderFault;
    dwEncoderFault.13 := Zone14.EncoderFault;
    dwEncoderFault.14 := Zone15.EncoderFault;
    dwEncoderFault.15 := Zone16.EncoderFault;
    dwEncoderFault.16 := Zone17.EncoderFault;
    dwEncoderFault.17 := Zone18.EncoderFault;
    dwEncoderFault.18 := Zone19.EncoderFault;
    dwEncoderFault.19 := Zone20.EncoderFault;
    
    dwEncoderRawFault.0 := Zone01.EncoderRawFault;
    dwEncoderRawFault.1 := Zone02.EncoderRawFault;
    dwEncoderRawFault.2 := Zone03.EncoderRawFault;
    dwEncoderRawFault.3 := Zone04.EncoderRawFault;
    dwEncoderRawFault.4 := Zone05.EncoderRawFault;
    dwEncoderRawFault.5 := Zone06.EncoderRawFault;
    dwEncoderRawFault.6 := Zone07.EncoderRawFault;
    dwEncoderRawFault.7 := Zone08.EncoderRawFault;
    dwEncoderRawFault.8 := Zone09.EncoderRawFault;
    dwEncoderRawFault.9 := Zone10.EncoderRawFault;
    dwEncoderRawFault.10 := Zone11.EncoderRawFault;
    dwEncoderRawFault.11 := Zone12.EncoderRawFault;
    dwEncoderRawFault.12 := Zone13.EncoderRawFault;
    dwEncoderRawFault.13 := Zone14.EncoderRawFault;
    dwEncoderRawFault.14 := Zone15.EncoderRawFault;
    dwEncoderRawFault.15 := Zone16.EncoderRawFault;
    dwEncoderRawFault.16 := Zone17.EncoderRawFault;
    dwEncoderRawFault.17 := Zone18.EncoderRawFault;
    dwEncoderRawFault.18 := Zone19.EncoderRawFault;
    dwEncoderRawFault.19 := Zone20.EncoderRawFault;
    
    dwZoneReady.0 := Zone01.Ready;
    dwZoneReady.1 := Zone02.Ready;
    dwZoneReady.2 := Zone03.Ready;
    dwZoneReady.3 := Zone04.Ready;
    dwZoneReady.4 := Zone05.Ready;
    dwZoneReady.5 := Zone06.Ready;
    dwZoneReady.6 := Zone07.Ready;
    dwZoneReady.7 := Zone08.Ready;
    dwZoneReady.8 := Zone09.Ready;
    dwZoneReady.9 := Zone10.Ready;
    dwZoneReady.10 := Zone11.Ready;
    dwZoneReady.11 := Zone12.Ready;
    dwZoneReady.12 := Zone13.Ready;
    dwZoneReady.13 := Zone14.Ready;
    dwZoneReady.14 := Zone15.Ready;
    dwZoneReady.15 := Zone16.Ready;
    dwZoneReady.16 := Zone17.Ready;
    dwZoneReady.17 := Zone18.Ready;
    dwZoneReady.18 := Zone19.Ready;
    dwZoneReady.19 := Zone20.Ready;
    dwZoneReady.20 := Zone21.Ready;
    
    dwMotorOutput.0 := Zone01.ConvDrive;
    dwMotorOutput.1 := Zone02.ConvDrive;
    dwMotorOutput.2 := Zone03.ConvDrive;
    dwMotorOutput.3 := Zone04.ConvDrive;
    dwMotorOutput.4 := Zone05.ConvDrive;
    dwMotorOutput.5 := Zone06.ConvDrive;
    dwMotorOutput.6 := Zone07.ConvDrive;
    dwMotorOutput.7 := Zone08.ConvDrive;
    dwMotorOutput.8 := Zone09.ConvDrive;
    dwMotorOutput.9 := Zone10.ConvDrive;
    dwMotorOutput.10 := Zone11.ConvDrive;
    dwMotorOutput.11 := Zone12.ConvDrive;
    dwMotorOutput.12 := Zone13.ConvDrive;
    dwMotorOutput.13 := Zone14.ConvDrive;
    dwMotorOutput.14 := Zone15.ConvDrive;
    dwMotorOutput.15 := Zone16.ConvDrive;
    dwMotorOutput.16 := Zone17.ConvDrive;
    dwMotorOutput.17 := Zone18.ConvDrive;
    dwMotorOutput.18 := Zone19.ConvDrive;
    dwMotorOutput.19 := Zone20.ConvDrive;
    dwMotorOutput.20 := Zone21.ConvDrive;
    
    
    //=============================================================================
    // Виходи аварійних ламп зон
    //=============================================================================
    
    qAlarm01 := NOT Zone01.Ready;
    qAlarm02 := NOT Zone02.Ready;
    qAlarm03 := NOT Zone03.Ready;
    qAlarm04 := NOT Zone04.Ready;
    qAlarm05 := NOT Zone05.Ready;
    qAlarm06 := NOT Zone06.Ready;
    qAlarm07 := NOT Zone07.Ready;
    qAlarm08 := NOT Zone08.Ready;
    qAlarm09 := NOT Zone09.Ready;
    qAlarm10 := NOT Zone10.Ready;
    qAlarm11 := NOT Zone11.Ready;
    qAlarm12 := NOT Zone12.Ready;
    qAlarm13 := NOT Zone13.Ready;
    qAlarm14 := NOT Zone14.Ready;
    qAlarm15 := NOT Zone15.Ready;
    qAlarm16 := NOT Zone16.Ready;
    qAlarm17 := NOT Zone17.Ready;
    qAlarm18 := NOT Zone18.Ready;
    qAlarm19 := NOT Zone19.Ready;
    qAlarm20 := NOT Zone20.Ready;
    
    //=============================================================================
    // Сигнали Overflow для сортера
    //=============================================================================

    // Готовність входу не залежить від xSorterReadyToSend: це власний стан Overflow,
    // який сортер використовує як дозвіл на передачу наступної посилки.
    qOverflowReadyToReceive := Zone01.Ready;

    // Посилка фізично знаходиться на кінцевому датчику Zone21 і може бути
    // передана в сортер після його ReadyToReceive та натискання педалі.
    qOverflowParcelReady := xLineRun AND NOT xManualMode21 AND xSensor21;


    xAnyEncoderFault := (dwEncoderFault <> DWORD#0);
END_PROGRAM
