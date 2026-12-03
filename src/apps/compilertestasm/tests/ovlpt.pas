// A resident unit for ovlptr.pas: the routine pointer type, and a
// routine that calls a pointer, which may be an overlay routine's thunk.

Unit OvlPT;

Interface

Type
    PFunc = Function(n : Integer) : Integer;

Function PTCall(f : PFunc; n : Integer) : Integer;

Implementation

Function PTCall(f : PFunc; n : Integer) : Integer;
Begin
    PTCall := f(n);
End;

End.
