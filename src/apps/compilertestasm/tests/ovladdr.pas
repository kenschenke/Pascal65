Program OvlAddr;

// The compiler must refuse this program. RBHit is in an overlay unit, so
// a routine pointer to it could find another overlay in the window when
// it is called: @ of it is errOverlayRoutineAddress. compiletests.s
// compiles it on its own, expects exactly that error and doesn't run it.

Uses OvlRB;

Type
    Proc = Procedure;

Var
    p : Proc;

Begin
    p := @RBHit;
    p;
End.
