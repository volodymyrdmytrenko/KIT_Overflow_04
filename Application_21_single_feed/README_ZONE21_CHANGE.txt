ЗМІНИ ДЛЯ OVERFLOW: ІНДИВІДУАЛЬНИЙ MANUAL КОЖНОГО КОНВЕЄРА, ZONE20/ZONE21 ТА ОБМІН ІЗ СОРТЕРОМ

1. Загальна концепція Overflow
   Overflow є зворотною транспортною лінією після сортера. Посилки, які не були
   направлені на потрібний вихід, проходять Overflow та повертаються на повторне
   коло сортера. Орієнтовна довжина лінії - близько 150 м.

2. Загальний ПУСК/СТОП і ручний режим
   Загального ManualMode більше немає.

   Залишається xLineRun - загальна команда ПУСК/СТОП автоматичної частини Overflow.
   Вона не визначає режим окремих конвеєрів.

   Для кожного конвеєра додано окремий сигнал:
       xManualMode01 ... xManualMode21

   TRUE  - конкретний конвеєр переведений у ручний режим зі щита.
   FALSE - конкретний конвеєр працює в автоматичній логіці Overflow.

   ManualMode додано як аргумент до:
       FB_ConvControl
       FB_ConvSingleFeedControl
       FB_ConvZoneDiag

   Усередині FB автоматична робота конкретної зони дозволяється тільки коли:
       AutoEnable := Enable AND NOT ManualMode;

   У ручному режимі:
   - автоматичний ConvDrive цього конвеєра дорівнює FALSE;
   - Ready цього конвеєра дорівнює FALSE;
   - попередня зона бачить NextReady = FALSE і переходить у накопичення;
   - наступна зона не вимикається і продовжує працювати за власною автоматичною логікою;
   - автоматичний контроль швидкості енкодером для цієї зони вимикається.

   Ручне завдання швидкості, напрямку, реверсу та інших команд приводу в цьому
   коді не реалізується. Воно має бути окремим шаром ручного керування приводом.

3. Повернення окремого конвеєра з Manual в Auto
   Кожен FB формує локальний AutoEnable. Наростаючий фронт AutoEnable виникає:
   - після загального STOP -> START, якщо зона не в Manual;
   - після Manual -> Auto конкретної зони, якщо xLineRun уже TRUE.

   Цей фронт використовується для відновлення руху. Якщо коробка могла залишитися
   між датчиками, зона знову переходить до Transport та довозить її до контрольної
   точки. Якщо коробки немає, зона засинає після SleepTime.

4. Взаємодія сусідніх зон при Manual
   Приклад для Zone10:
       xManualMode10 = TRUE
       Zone10.Ready   = FALSE
       Zone10.ConvDrive = FALSE

   Zone09 отримує:
       NextReady := Zone10.Ready = FALSE
   тому переходить у накопичення згідно зі своїм режимом.

   Zone11 не залежить від xManualMode10 і продовжує працювати. Якщо оператор у
   ручному режимі Zone10 фізично передасть коробку далі, Zone11 обробить свій
   UpstreamSensor звичайним способом.

5. Обмін із сортером на вході Overflow
   Сигнали:
   - xSorterReadyToSend      - сортер готовий передавати посилки в Overflow;
   - qOverflowReadyToReceive - Overflow готовий прийняти наступну посилку.

   Для Zone01 використовується:
       xInfeedQualified := xInfeedSensor AND xSorterReadyToSend;

   Готовність Overflow формується безпосередньо від Zone01:
       qOverflowReadyToReceive := Zone01.Ready;

   Тому якщо Zone01 переведена в Manual або xLineRun = FALSE, сигнал готовності
   автоматично стає FALSE.

6. Zone20 - поштучна передача на Zone21
   Zone20 працює через FB_ConvSingleFeedControl усередині FB_ConvZoneDiag.
   Після видачі однієї коробки та спадного фронту xSensor20 наступна видача
   блокується. Розблокування відбувається тільки після повного циклу xSensor21:
       FALSE -> TRUE -> FALSE.

   Zone20 може прийняти наступну коробку на себе та утримувати її, але не видасть
   її на Zone21, доки попередня коробка повністю не залишить Zone21.

   Якщо Zone21 перевести в Manual:
       Zone21.Ready = FALSE
   тому Zone20 не видає нову коробку на Zone21.

7. Zone21 - кінцевий приводний рольган
   Zone21 приймає тільки одну коробку за один цикл.

   У FB_ConvSingleFeedControl додано ParcelReserved.
   ParcelReserved стає TRUE одразу після прийняття коробки від Zone20, ще до того,
   як коробка доїде до xSensor21.

   Ready для поштучного FB формується так, щоб Zone21:
   - була Ready тільки коли не має зарезервованої коробки;
   - ставала NOT Ready одразу після прийняття однієї коробки;
   - залишалася NOT Ready під час руху коробки до xSensor21;
   - залишалася NOT Ready, поки коробка стоїть на xSensor21;
   - знову ставала Ready тільки після завершення видачі та звільнення xSensor21.

8. Видача Zone21 у сортер
   Сигнали:
   - xSorterReadyToReceive - сортер готовий прийняти коробку з Overflow;
   - qOverflowParcelReady  - коробка стоїть на xSensor21 і Zone21 працює в Auto;
   - xFootPedal21          - підтвердження оператора на видачу однієї коробки.

   Автоматичний дозвіл на видачу:
       xRelease21 := xLineRun
                     AND NOT xManualMode21
                     AND xSorterReadyToReceive
                     AND FootPedal21Trig.Q;

   Один новий фронт педалі дозволяє тільки одну видачу. Утримання педалі не може
   автоматично видати наступну коробку.

9. Енкодерна діагностика
   Для зон 01...20 енкодерна діагностика зберігається.
   Якщо конкретна зона в ManualMode, автоматичний контроль швидкості її енкодера
   вимикається, оскільки ручна швидкість або напрямок можуть відрізнятися від
   автоматичних налаштувань.

   Zone21 у цій версії не має енкодера.

10. Формат ST-файлів
   END_FUNCTION та END_FUNCTION_BLOCK не додаються, оскільки в поточному способі
   перенесення коду в EcoStruxure Machine Expert вони викликали помилки.
   END_PROGRAM та END_TYPE залишені без змін.

11. Основні змінні для комп'ютерного тестування
   xLineRun
   xManualMode01 ... xManualMode21
   xSorterReadyToSend
   xSorterReadyToReceive
   qOverflowReadyToReceive
   qOverflowParcelReady
   xInfeedSensor
   xInfeedQualified
   xSensor19
   xSensor20
   xSensor21
   xFootPedal21
   xRelease21
   Zone20.State
   Zone20.Ready
   Zone20.Releasing
   Zone20.WaitingDownstream
   Zone21.State
   Zone21.Ready
   Zone21.ParcelReserved
   Zone21.Releasing
   qMotor20
   qMotor21
