// A resident unit for ovlrun.pas. OvlRA calls it while OvlRA is in the
// window, and its call to OvlRB must put OvlRA back when it returns.

Unit OvlRR;

Interface

Function RRChain : Integer;
Function RRSum(n : Integer) : Integer;

Implementation

Uses OvlRB;

Function RRChain : Integer;
Begin
    RBHit;
    RRChain := rbHits;
End;

// A unit's function that calls itself
Function RRSum(n : Integer) : Integer;
Begin
    If n = 0 Then RRSum := 0 Else RRSum := RRSum(n - 1) + n;
End;

End.
