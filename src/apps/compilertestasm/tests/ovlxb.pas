// An overlay unit for ovlcross.pas. OvlXA calls it, and it calls the
// resident OvlXR, which runs OvlXA again. OvlXB must be back in the
// window when OvlXR returns: XBLocal is a plain call into its own code.

Unit OvlXB;

(* $Overlay *)

Interface

Var
    xbMark : Integer;

Function XBRun(n : Integer) : Integer;
Function XBId : Integer;

Implementation

Uses OvlXR;

Function XBLocal(n : Integer) : Integer;
Begin
    XBLocal := n + 200;
End;

Function XBRun(n : Integer) : Integer;
Var
    t : Integer;
Begin
    t := XRRun(n + 1);
    xbMark := XBLocal(XBId);
    XBRun := t + 100;
End;

Function XBId : Integer;
Begin
    XBId := 2;
End;

End.
