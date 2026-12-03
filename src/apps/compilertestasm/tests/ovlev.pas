// An overlay unit for ovlrecur.pas and ovlfail.pas. It calls OvlOd, which
// calls it back, so each level of the recursion is a switch.

Unit OvlEv;

(* $Overlay *)

Interface

Var
    evDepth, evMax : Integer;

Function IsEven(n : Integer) : Boolean;
Function EvSum(n : Integer) : Integer;

Implementation

Uses OvlOd;

Function IsEven(n : Integer) : Boolean;
Begin
    If n = 0 Then IsEven := true Else IsEven := IsOdd(n - 1);
End;

// The sum of 1 to n. Each level counts its depth, which must be back to
// what it was when the level returns.
Function EvSum(n : Integer) : Integer;
Var
    t, d : Integer;
Begin
    evDepth := evDepth + 1;
    d := evDepth;
    If evDepth > evMax Then evMax := evDepth;
    If n <= 0 Then t := 0 Else t := OdSum(n - 1) + n;
    If d <> evDepth Then t := -1;
    evDepth := evDepth - 1;
    EvSum := t;
End;

End.
