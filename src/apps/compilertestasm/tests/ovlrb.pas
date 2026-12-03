// An overlay unit for ovlrun.pas. The program, OvlRA and OvlRR call it
// through the overlay manager.

Unit OvlRB;

(* $Overlay *)

Interface

Var
    rbHits : Integer = 100;

Procedure RBHit;
Function RBTriple(n : Integer) : Integer;
Function RBSuffix : String;

Implementation

Procedure RBHit;
Begin
    rbHits := rbHits + 1;
End;

Function RBTriple(n : Integer) : Integer;
Begin
    RBTriple := n * 3;
End;

Function RBSuffix : String;
Begin
    RBSuffix := '-b';
End;

End.
