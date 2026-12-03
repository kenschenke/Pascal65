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

// Each pass of the loop calls OvlRB, which must put this unit back.
// (A routine here that calls itself gets an undefined label at link
// time, so this doesn't recurse: plans/overlays.md, Phase 4.)
Function RADeep(n : Integer) : Integer;
Var
    i, t : Integer;
Begin
    t := 0;
    For i := 1 To n Do
        t := t + RBTriple(1);
    RADeep := t;
End;

End.
