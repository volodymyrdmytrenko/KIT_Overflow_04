FUNCTION F_DeltaMs : UDINT
VAR_INPUT
    NowMs  : UDINT;
    ThenMs : UDINT;
END_VAR

    (* Обчислення різниці з урахуванням переповнення
       системного мілісекундного лічильника *)
    
    IF NowMs >= ThenMs THEN
        F_DeltaMs := NowMs - ThenMs;
    ELSE
        F_DeltaMs :=
            (UDINT#4294967295 - ThenMs)
            + NowMs
            + UDINT#1;
    END_IF;
