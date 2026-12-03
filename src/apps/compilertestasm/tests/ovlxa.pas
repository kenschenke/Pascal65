// An overlay unit for ovlcross.pas. XAStart calls OvlXB, which calls the
// resident OvlXR, which calls XAAgain here through the program. OvlXA must
// be back in the window after each returns: XALocal is a plain call into
// its own code.

Unit OvlXA;

(* $Overlay *)

Interface

Var
    xaMark : Integer;

Function XAStart(n : Integer) : Integer;
Function XAAgain(n : Integer) : Integer;
Function XAId : Integer;

Implementation

Uses OvlXB;

Function XALocal(n : Integer) : Integer;
Begin
    XALocal := n + 100;
End;

Function XAStart(n : Integer) : Integer;
Var
    t : Integer;
Begin
    t := XBRun(n);
    xaMark := XALocal(XAId);
    XAStart := t + 10;
End;

Function XAAgain(n : Integer) : Integer;
Begin
    XAAgain := XALocal(n) - 100 + n;
End;

Function XAId : Integer;
Begin
    XAId := 1;
End;

End.
