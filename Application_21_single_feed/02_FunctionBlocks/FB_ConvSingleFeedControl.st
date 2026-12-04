FUNCTION_BLOCK FB_ConvSingleFeedControl
VAR_INPUT
    // Загальний дозвіл автоматичної роботи лінії (ПУСК/СТОП).
    Enable : BOOL := TRUE;

    // Індивідуальний ручний режим цього конвеєра.
    // У ручному режимі автоматична команда двигуна вимикається, Ready = FALSE.
    // Ручна швидкість, реверс та інші ручні команди реалізуються окремо.
    ManualMode : BOOL := FALSE;

    // Датчик попереднього конвеєра / попередньої зони.
    UpstreamSensor : BOOL;

    // Кінцевий датчик цього конвеєра.
    OwnSensor : BOOL;

    // Дозвіл на видачу коробки з цього конвеєра.
    // Після початку видачі дозвіл внутрішньо фіксується, тому він може бути
    // коротким імпульсом (наприклад, від ножної педалі на кінцевому рольгані).
    NextReady : BOOL;

    // TRUE для проміжної зони поштучної подачі (Zone20 -> Zone21).
    // Після видачі однієї коробки наступна видача блокується, доки
    // кінцевий датчик наступної зони спочатку не займеться, а потім знову не звільниться.
    TrackDownstreamCycle : BOOL := FALSE;
    DownstreamSensor     : BOOL := FALSE;

    // Має бути більшим за нормальний час проходження продукту через цю зону.
    SleepTime : TIME := T#20s;
END_VAR

VAR_OUTPUT
    ConvDrive : BOOL;
    Ready     : BOOL;

    // Sleeping     = порожньо / очікування продукту
    // Transport    = двигун переміщує продукт
    // Accumulation = одна коробка утримується на OwnSensor
    State : E_ZoneState := E_ZoneState.Sleeping;

    // Імпульс тривалістю один цикл ПЛК, коли видана коробка залишає OwnSensor.
    ReleaseDone : BOOL;

    // Діагностичні прапорці.
    Releasing         : BOOL;
    WaitingDownstream : BOOL;
    ReleasePermitted  : BOOL;

    // TRUE від моменту прийняття однієї коробки на цей конвеєр до моменту,
    // коли ця коробка повністю залишить OwnSensor під час штатної видачі.
    // Саме цей прапорець гарантує, що Zone21 стає NOT Ready одразу після
    // прийняття коробки, а не лише після спрацювання її кінцевого датчика.
    ParcelReserved : BOOL;
END_VAR

VAR
    // Локальний дозвіл автоматичної роботи саме цього конвеєра.
    AutoEnable : BOOL;

    AutoEnableTrig : R_TRIG;
    UpstreamTrig   : R_TRIG;
    OwnFallTrig    : F_TRIG;

    SleepWatchdog : FB_Watchdog;

    // TRUE від моменту дозволу на видачу до моменту, коли коробка залишить
    // OwnSensor. У цей період NextReady може перейти у FALSE без зупинки конвеєра.
    ReleaseActive : BOOL;

    // Використовується лише коли TrackDownstreamCycle = TRUE.
    // Запобігає видачі другої коробки, доки попередня коробка
    // переміщується по наступному конвеєру або очікує на ньому.
    TransferLocked : BOOL;
    DownstreamSeen : BOOL;

    // Запобігає повторному прийманню тієї самої коробки при постійно активному
    // датчику попередньої зони.
    UpstreamAccepted : BOOL;
END_VAR


    //==========================================================================
    // Локальний дозвіл Auto та детектори фронтів
    //==========================================================================
    AutoEnable := Enable AND NOT ManualMode;

    AutoEnableTrig(CLK := AutoEnable);
    UpstreamTrig(CLK := UpstreamSensor);
    OwnFallTrig(CLK := OwnSensor);


    // Нову коробку з попередньої зони можна розпізнати після звільнення
    // датчика попередньої зони. ParcelReserved при цьому не скидається:
    // він зберігає факт, що одна коробка вже належить цьому конвеєру.
    IF NOT UpstreamSensor THEN
        UpstreamAccepted := FALSE;
    END_IF;


    //==========================================================================
    // Блокування поштучної подачі на наступну зону
    //==========================================================================
    IF TrackDownstreamCycle THEN

        // Якщо кінцевий датчик наступної зони зайнятий, попередня коробка
        // однозначно знаходиться у наступній зоні.
        IF DownstreamSensor THEN
            TransferLocked := TRUE;
            DownstreamSeen := TRUE;
        END_IF;

        // Нову видачу дозволяємо тільки після повного циклу наступного датчика:
        // FALSE -> TRUE -> FALSE.
        IF TransferLocked
           AND DownstreamSeen
           AND NOT DownstreamSensor THEN

            TransferLocked := FALSE;
            DownstreamSeen := FALSE;
        END_IF;

    ELSE
        TransferLocked := FALSE;
        DownstreamSeen := FALSE;
    END_IF;


    ReleasePermitted :=
        AutoEnable
        AND NextReady
        AND NOT TransferLocked;

    WaitingDownstream :=
        AutoEnable
        AND TrackDownstreamCycle
        AND TransferLocked;


    //==========================================================================
    // Сторожовий контроль руху до OwnSensor
    //==========================================================================
    SleepWatchdog(
        Enable := AutoEnable
                  AND (State = E_ZoneState.Transport)
                  AND NOT ReleaseActive,
        Kick   := UpstreamTrig.Q,
        PT     := SleepTime
    );


    // Циклічні виходи за замовчуванням.
    ConvDrive := FALSE;
    ReleaseDone := FALSE;
    Releasing := ReleaseActive;


    // У Manual автоматичний вихід завжди вимкнений, а Ready завжди FALSE.
    // Стан та резервування коробки зберігаються, щоб після повернення в Auto
    // відновити роботу без автоматичного впливу на сусідні зони.
    IF NOT AutoEnable THEN
        Ready := FALSE;
        RETURN;
    END_IF;


    //==========================================================================
    // Відновлення після STOP -> START або Manual -> Auto
    //==========================================================================
    IF AutoEnableTrig.Q THEN

        // Старий незавершений автоматичний цикл видачі не продовжуємо "всліпу".
        // Якщо коробка все ще стоїть на OwnSensor, вона знову чекатиме штатного
        // NextReady. Якщо коробка залишилася між датчиками, конвеєр довезе її вперед.
        ReleaseActive := FALSE;
        Releasing := FALSE;

        IF OwnSensor THEN
            ParcelReserved := TRUE;
            State := E_ZoneState.Accumulation;
        ELSE
            State := E_ZoneState.Transport;
        END_IF;

        // Якщо коробка вже стоїть на датчику попередньої зони, вважаємо цей
        // рівень прийнятим, щоб не запускати той самий цикл повторно.
        IF UpstreamSensor THEN
            UpstreamAccepted := TRUE;
            ParcelReserved := TRUE;
        END_IF;
    END_IF;


    //==========================================================================
    // Основний автомат станів
    //==========================================================================
    CASE State OF

        //------------------------------------------------------------------
        // Порожньо / очікування коробки.
        //------------------------------------------------------------------
        E_ZoneState.Sleeping:

            ReleaseActive := FALSE;
            Releasing := FALSE;

            // Коробка вже може стояти на OwnSensor після запуску ПЛК або
            // після ручного переміщення.
            IF OwnSensor THEN

                ParcelReserved := TRUE;

                IF ReleasePermitted THEN
                    ReleaseActive := TRUE;
                    Releasing := TRUE;
                    ConvDrive := TRUE;
                    State := E_ZoneState.Transport;
                ELSE
                    State := E_ZoneState.Accumulation;
                END_IF;

            // Приймаємо тільки одну нову коробку. Як тільки датчик попередньої
            // зони повідомив про коробку, ця зона одразу стає NOT Ready через
            // ParcelReserved, навіть якщо коробка ще не доїхала до OwnSensor.
            ELSIF UpstreamSensor AND NOT UpstreamAccepted AND NOT ParcelReserved THEN

                UpstreamAccepted := TRUE;
                ParcelReserved := TRUE;
                ConvDrive := TRUE;
                State := E_ZoneState.Transport;

            END_IF;


        //------------------------------------------------------------------
        // Коробка переміщується через цю зону / виходить із неї.
        //------------------------------------------------------------------
        E_ZoneState.Transport:

            ConvDrive := TRUE;

            // Якщо зона вже була запущена (наприклад, після загального ПУСКУ) і
            // нова коробка з'явилася на UpstreamSensor пізніше, резервуємо її
            // одразу по факту прийняття. Це не дозволяє поштучній зоні повідомити
            // Ready для другої коробки, поки перша ще рухається до OwnSensor.
            IF UpstreamSensor AND NOT UpstreamAccepted AND NOT ParcelReserved THEN
                UpstreamAccepted := TRUE;
                ParcelReserved := TRUE;
            END_IF;

            IF ReleaseActive THEN

                // Після початку видачі NextReady навмисно ігнорується.
                // Зупинка виконується точно по спадному фронту OwnSensor.
                IF OwnFallTrig.Q THEN

                    ConvDrive := FALSE;
                    ReleaseActive := FALSE;
                    Releasing := FALSE;
                    ReleaseDone := TRUE;
                    ParcelReserved := FALSE;
                    State := E_ZoneState.Sleeping;

                    IF TrackDownstreamCycle THEN
                        TransferLocked := TRUE;

                        // На дуже коротких конвеєрах датчик наступної зони вже може
                        // бути активним, тому його поточний стан фіксуємо одразу.
                        IF DownstreamSensor THEN
                            DownstreamSeen := TRUE;
                        ELSE
                            DownstreamSeen := FALSE;
                        END_IF;
                    END_IF;

                END_IF;

            ELSE

                // Якщо коробка фізично досягла кінця зони, резервування повинно
                // бути активним навіть після перезапуску або ручного втручання.
                IF OwnSensor THEN

                    ParcelReserved := TRUE;

                    IF ReleasePermitted THEN
                        ReleaseActive := TRUE;
                        Releasing := TRUE;
                    ELSE
                        ConvDrive := FALSE;
                        State := E_ZoneState.Accumulation;
                    END_IF;

                ELSIF SleepWatchdog.Q THEN

                    // Якщо за час SleepTime жодна коробка не досягла OwnSensor,
                    // вважаємо зону порожньою і знімаємо можливе старе резервування.
                    ConvDrive := FALSE;
                    ParcelReserved := FALSE;
                    State := E_ZoneState.Sleeping;

                END_IF;

            END_IF;


        //------------------------------------------------------------------
        // Одна коробка стоїть на OwnSensor і очікує дозволу.
        //------------------------------------------------------------------
        E_ZoneState.Accumulation:

            ConvDrive := FALSE;
            ReleaseActive := FALSE;
            Releasing := FALSE;

            IF OwnSensor THEN
                ParcelReserved := TRUE;

                IF ReleasePermitted THEN
                    ReleaseActive := TRUE;
                    Releasing := TRUE;
                    ConvDrive := TRUE;
                    State := E_ZoneState.Transport;
                END_IF;

            ELSE
                // Коробку було прибрано/переміщено без штатного циклу видачі.
                // Фізично зона знову вільна.
                ParcelReserved := FALSE;

                IF AutoEnableTrig.Q THEN
                    ConvDrive := TRUE;
                    State := E_ZoneState.Transport;
                ELSE
                    State := E_ZoneState.Sleeping;
                END_IF;
            END_IF;

    END_CASE;


    // Ready означає, що цей конвеєр може прийняти саме наступну одну коробку.
    // Для Zone21 Ready стає FALSE одразу після прийняття коробки від Zone20 і
    // повертається TRUE тільки після повного звільнення OwnSensor при видачі.
    Ready := AutoEnable AND NOT ParcelReserved AND NOT OwnSensor;
