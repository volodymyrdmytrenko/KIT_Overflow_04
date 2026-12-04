FUNCTION_BLOCK FB_ConvControl

VAR_INPUT
    // TRUE  - увімкнено покрокове накопичення.
    // FALSE - звичайний режим транспортування.
    AccumulationEnabled : BOOL := TRUE;

    // Загальний дозвіл автоматичної роботи лінії (ПУСК/СТОП).
    Enable : BOOL := TRUE;

    // Індивідуальний ручний режим цього конвеєра.
    // У ручному режимі автоматична команда двигуна вимикається, Ready = FALSE,
    // а сусідні конвеєри продовжують працювати за власною логікою.
    ManualMode : BOOL := FALSE;

    UpstreamSensor : BOOL;
    OwnSensor      : BOOL;
    NextReady      : BOOL;

    // Має бути більшим за нормальний час проходження продукту через зону.
    SleepTime : TIME := T#20S;

    // Додатковий рух у режимі покрокового накопичення.
    StepTime  : TIME := T#500ms;
END_VAR

VAR_OUTPUT
    ConvDrive : BOOL;
    Ready     : BOOL;

    State : E_ZoneState := E_ZoneState.Sleeping;
END_VAR

VAR
    // Локальний дозвіл автоматичної роботи саме цього конвеєра.
    AutoEnable : BOOL;

    // Автомат станів.
    PrevState : E_ZoneState := E_ZoneState.Sleeping;
    StateInit : BOOL;

    // Послідовність накопичення.
    AccumPhase : E_AccumPhase := E_AccumPhase.Waiting;

    // Виявлення фронтів.
    AutoEnableTrig : R_TRIG;
    UpstreamTrig   : R_TRIG;

    // Таймери.
    SleepWatchdog : FB_Watchdog;
    StepPulse     : TON;
END_VAR

    // Автоматична робота дозволена лише коли лінія запущена і саме цей
    // конвеєр не переведений у ручний режим.
    AutoEnable := Enable AND NOT ManualMode;

    // Детектори фронтів опрацьовуються постійно.
    // Фронт AutoEnable виникає як після загального ПУСКУ, так і після
    // повернення цього конкретного конвеєра з Manual в Auto.
    AutoEnableTrig(
        CLK := AutoEnable
    );

    UpstreamTrig(
        CLK := UpstreamSensor
    );


    SleepWatchdog(
        Enable := AutoEnable AND (State = E_ZoneState.Transport),
        Kick   := UpstreamTrig.Q,
        PT     := SleepTime
    );


    StepPulse(
        IN := AutoEnable
              AND AccumulationEnabled
              AND (State = E_ZoneState.Accumulation)
              AND (AccumPhase = E_AccumPhase.Overrun)
              AND NOT OwnSensor,
        PT := StepTime
    );


    // Автоматична команда двигуна за замовчуванням вимкнена.
    // Фактичне ручне керування швидкістю/реверсом реалізується окремим шаром
    // і не входить до цього FB.
    ConvDrive := FALSE;


    // У ручному режимі зона завжди сигналізує попередній зоні NOT Ready.
    // Тому попередній конвеєр переходить у накопичення, а наступний конвеєр
    // залишається незалежним і продовжує працювати у своєму режимі.
    Ready := AutoEnable AND NOT OwnSensor;


    IF NOT AutoEnable THEN
        // Стан автомата зберігається. Після повернення в Auto фронт
        // AutoEnableTrig дозволить повторно перевірити фізичний стан зони.
        RETURN;
    END_IF;


    StateInit := (State <> PrevState);
    PrevState := State;


    CASE State OF

        E_ZoneState.Sleeping:

            IF StateInit THEN
                AccumPhase := E_AccumPhase.Waiting;
            END_IF;

            // Після нового дозволу автоматичної роботи зона запускається навіть без
            // нового фронту датчика попередньої зони. Це дозволяє довезти продукт,
            // який після STOP або ручного режиму залишився між датчиками.
            // Порожня зона згодом автоматично перейде в Sleeping за SleepTime.
            IF AutoEnableTrig.Q OR UpstreamTrig.Q THEN
                State := E_ZoneState.Transport;
            END_IF;


        E_ZoneState.Transport:

            ConvDrive := TRUE;

            // Покрокове накопичення: негайно зупинити, якщо наступна зона недоступна.
            IF AccumulationEnabled AND NOT NextReady THEN

                ConvDrive := FALSE;
                State := E_ZoneState.Accumulation;

            // Режим транспортування: довести продукт до OwnSensor, після чого зупинитися,
            // якщо наступна зона не готова (у тому числі якщо вона в Manual).
            ELSIF NOT AccumulationEnabled
                  AND NOT NextReady
                  AND OwnSensor THEN

                ConvDrive := FALSE;
                State := E_ZoneState.Accumulation;

            ELSIF SleepWatchdog.Q AND NOT OwnSensor THEN

                ConvDrive := FALSE;
                State := E_ZoneState.Sleeping;

            END_IF;


        E_ZoneState.Accumulation:

            IF StateInit THEN
                AccumPhase := E_AccumPhase.Waiting;
            END_IF;

            // Якщо під час STOP або ручного режиму продукт був переміщений і
            // OwnSensor звільнився, новий фронт AutoEnable повертає зону до
            // транспортного режиму. Якщо наступна зона все ще NOT Ready,
            // штатна логіка Transport знову зупинить цей конвеєр.
            IF AutoEnableTrig.Q AND NOT OwnSensor THEN

                ConvDrive := TRUE;
                State := E_ZoneState.Transport;

            ELSIF NextReady THEN

                ConvDrive := TRUE;
                State := E_ZoneState.Transport;

            ELSIF OwnSensor THEN

                ConvDrive := FALSE;
                AccumPhase := E_AccumPhase.Waiting;

            ELSIF NOT AccumulationEnabled THEN

                // Режим транспортування: безперервно рухати продукт у напрямку OwnSensor.
                ConvDrive := TRUE;
                State := E_ZoneState.Transport;

            ELSE

                CASE AccumPhase OF

                    E_AccumPhase.Waiting:

                        ConvDrive := FALSE;

                        IF UpstreamSensor THEN
                            ConvDrive := TRUE;
                            AccumPhase := E_AccumPhase.Pulling;
                        END_IF;


                    E_AccumPhase.Pulling:

                        ConvDrive := TRUE;

                        IF NOT UpstreamSensor THEN
                            AccumPhase := E_AccumPhase.Overrun;
                        END_IF;


                    E_AccumPhase.Overrun:

                        ConvDrive := TRUE;

                        IF StepPulse.Q THEN
                            ConvDrive := FALSE;
                            AccumPhase := E_AccumPhase.Waiting;
                        END_IF;

                END_CASE;

            END_IF;

    END_CASE;
