// A resident unit for ovlcross.pas. OvlXB calls it, and it calls OvlXA
// back through a routine pointer to a program function (a unit can't use
// a unit that uses it, and @ can't name an overlay routine).

Unit OvlXR;

Interface

Type
    XFunc = Function(n : Integer) : Integer;

Var
    xrCall : XFunc;
    xrRuns : Integer;

Function XRRun(n : Integer) : Integer;

Implementation

Function XRRun(n : Integer) : Integer;
Var
    t : Integer;
Begin
    xrRuns := xrRuns + 1;
    t := xrCall(n);
    XRRun := t + 1000;
End;

End.
