// Parser directive test: an overlay unit with $Overlay before Interface.
// rundirtest.s checks the flag reaches the unit's type.
Unit OvlDirs1;
(* $Overlay *)

Interface

Procedure Proc;

Implementation

Procedure Proc;
Begin
End;

End.
