// An overlay unit for ovlcall.pas. Its call to the other overlay unit,
// OvlB, goes through the overlay manager. Its calls to the resident
// unit OvlR and to its own routines, an entry (SumA) or not (Inner),
// are plain calls.

Unit OvlA;

(* $Overlay *)

Interface

Var
    aRuns : Integer;

Procedure RunA;
Function SumA(n : Integer) : Integer;

Implementation

Uses OvlB, OvlR;

Procedure Inner;
Begin
    BHit;
End;

Function SumA(n : Integer) : Integer;
Begin
    SumA := n + bHits;
End;

Procedure RunA;
Begin
    Inner;
    RunR;
    aRuns := SumA(1);
End;

End.
