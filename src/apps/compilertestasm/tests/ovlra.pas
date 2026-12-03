// An overlay unit for ovlrun.pas. Its calls to OvlRB go through the
// overlay manager, which must put this unit back in the window before
// each returns. Its call to the resident OvlRR is a plain call.

Unit OvlRA;

(* $Overlay *)

Interface

Var
    raCount : Integer = 5;
    raName : String = 'alpha';

Function RAAdd(n : Integer) : Integer;
Function RATriple(n : Integer) : Integer;
Function RAName2 : String;
Function RAChain : Integer;
Function RADeep(n : Integer) : Integer;

Implementation

Uses OvlRB, OvlRR;

Function RAAdd(n : Integer) : Integer;
Begin
    RAAdd := raCount + n;
End;

Function RATriple(n : Integer) : Integer;
Var
    t : Integer;
Begin
    t := RBTriple(n);
    RATriple := t + 1;
End;

Function RAName2 : String;
Begin
    RAName2 := raName + RBSuffix;
End;

Function RAChain : Integer;
Var
    n : Integer;
Begin
    n := RRChain;
    RAChain := n + 100;
End;

// Each call calls OvlRB, which must put this unit back, then calls
// itself with a plain call.
Function RADeep(n : Integer) : Integer;
Begin
    If n = 0 Then RADeep := 0
    Else RADeep := RBTriple(1) + RADeep(n - 1);
End;

End.
