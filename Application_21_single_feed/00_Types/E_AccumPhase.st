{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_AccumPhase :
(
    Waiting,    // чекаємо коробку на UpstreamSensor
    Pulling,    // затягуємо коробку в поточну зону
    Overrun     // після звільнення датчика їдемо ще StepTime
);
END_TYPE
