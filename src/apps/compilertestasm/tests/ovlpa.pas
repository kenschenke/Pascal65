// An overlay unit for ovlptr.pas. PASetPriv takes @ of a private
// routine, whose thunk names this unit's own overlay. PAOther takes @ of
// OvlPB's PBTimes and has OvlPT call it, then runs its own code (PALocal),
// so OvlPA must be back in the window.

Unit OvlPA;

(* $Overlay *)

Interface

Uses OvlPT;

Var
    paPriv : PFunc;

Function PAPlus(n : Integer) : Integer;
Function PAOther(n : Integer) : Integer;
Procedure PASetPriv;

Implementation

Uses OvlPB;

Function PALocal(n : Integer) : Integer;
Begin
    PALocal := n + 1;
End;

Function PATriple(n : Integer) : Integer;
Begin
    PATriple := n * 3;
End;

Function PAPlus(n : Integer) : Integer;
Begin
    PAPlus := PALocal(n) + 1000;
End;

Function PAOther(n : Integer) : Integer;
Var
    t : Integer;
Begin
    t := PTCall(@PBTimes, n);
    PAOther := t + PALocal(0);
End;

Procedure PASetPriv;
Begin
    paPriv := @PATriple;
End;

End.
