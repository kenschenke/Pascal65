// A resident unit for ovlrun.pas. OvlRA calls it while OvlRA is in the
// window, and its call to OvlRB must put OvlRA back when it returns.

Unit OvlRR;

Interface

Function RRChain : Integer;

Implementation

Uses OvlRB;

Function RRChain : Integer;
Begin
    RBHit;
    RRChain := rbHits;
End;

End.
