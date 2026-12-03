// An overlay unit for ovlcall.pas (plans/overlays.md). OvlA, OvlR and
// the program call it from outside it, through the overlay manager.

Unit OvlB;

(* $Overlay *)

Interface

Var
    bHits : Integer;

Procedure BHit;

Implementation

Procedure BHit;
Begin
    bHits := bHits + 1;
End;

End.
