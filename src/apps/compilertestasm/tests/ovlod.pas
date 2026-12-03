// An overlay unit for ovlrecur.pas and ovlfail.pas. OvlEv calls it, and
// it calls OvlEv back through OvlRc's routine pointers.

Unit OvlOd;

(* $Overlay *)

Interface

Function IsOdd(n : Integer) : Boolean;
Function OdSum(n : Integer) : Integer;

Implementation

Uses OvlRc;

Function IsOdd(n : Integer) : Boolean;
Begin
    If n = 0 Then IsOdd := false Else IsOdd := rcEven(n - 1);
End;

Function OdSum(n : Integer) : Integer;
Var
    t : Integer;
Begin
    If n <= 0 Then OdSum := 0
    Else
    Begin
        t := rcSum(n - 1);
        OdSum := t + n;
    End;
End;

End.
