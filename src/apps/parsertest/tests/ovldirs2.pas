// Parser directive test: $Overlay after Interface, twice, which is
// harmless. rundirtest.s checks the flag reaches the unit's type.
Unit OvlDirs2;

Interface

(* $Overlay *)
(* $Overlay *)

Var Overlay : Integer;

Implementation

End.
