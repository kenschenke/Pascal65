// A resident unit for ovlrecur.pas and ovlfail.pas. OvlOd calls OvlEv
// back through these routine pointers, to program functions, since a
// unit can't use a unit that uses it and @ can't name an overlay routine.

Unit OvlRc;

Interface

Type
    RcBool = Function(n : Integer) : Boolean;
    RcInt = Function(n : Integer) : Integer;

Var
    rcEven : RcBool;
    rcSum : RcInt;

Implementation

End.
