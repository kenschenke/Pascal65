// An overlay unit for ovlbasic.pas. The program calls it between its
// calls into OvlBA, so OvlBA's code leaves the window.

Unit OvlBB;

(* $Overlay *)

Interface

Var
    bbVal : Integer = 3;

Function BBDouble(n : Integer) : Integer;

Implementation

Function BBDouble(n : Integer) : Integer;
Begin
    BBDouble := n * 2;
End;

End.
