FUNCTION_BLOCK FB_Watchdog

VAR_INPUT
    Enable : BOOL;
    Kick   : BOOL;
    PT     : TIME;
END_VAR

VAR_OUTPUT
    Q : BOOL;
    ET : TIME;
END_VAR

VAR
    Timer : TON;
END_VAR

    Timer(
        IN := Enable AND NOT Kick,
        PT := PT
    );
    
    Q := Timer.Q;
