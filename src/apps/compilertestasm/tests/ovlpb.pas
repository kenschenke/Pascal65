// An overlay unit for ovlptr.pas. PBCallPtr calls a routine pointer,
// which may switch to another overlay, then runs its own code (PBLocal),
// so OvlPB must be back in the window. PBSetSelf takes @ of its own
// interface routine.

Unit OvlPB;

(* $Overlay *)

Interface

Uses OvlPT;

Var
    pbSelf : PFunc;

Function PBTimes(n : Integer) : Integer;
Function PBCallPtr(f : PFunc; n : Integer) : Integer;
Procedure PBSetSelf;

Implementation

Function PBLocal(n : Integer) : Integer;
Begin
    PBLocal := n;
End;

Function PBTimes(n : Integer) : Integer;
Begin
    PBTimes := PBLocal(n) * 2;
End;

Function PBCallPtr(f : PFunc; n : Integer) : Integer;
Var
    t : Integer;
Begin
    t := f(n);
    PBCallPtr := t + PBLocal(5);
End;

Procedure PBSetSelf;
Begin
    pbSelf := @PBTimes;
End;

End.
