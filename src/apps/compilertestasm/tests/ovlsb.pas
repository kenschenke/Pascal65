// An overlay unit for ovlstr.pas. OvlSA passes it string literals of its
// own, which are in OvlSA's overlay, not this one.

Unit OvlSB;

(* $Overlay *)

Interface

Var
    sbLast : String = 'none';

Function SBEcho(s : String) : String;
Function SBWrap(s : String) : String;
Function SBLit : String;
Function SBLen(s : String) : Integer;
Procedure SBKeep(s : String);

Implementation

Function SBEcho(s : String) : String;
Begin
    SBEcho := s;
End;

Function SBWrap(s : String) : String;
Begin
    SBWrap := '[' + s + ']';
End;

Function SBLit : String;
Begin
    SBLit := 'from sb';
End;

Function SBLen(s : String) : Integer;
Begin
    SBLen := Length(s);
End;

Procedure SBKeep(s : String);
Begin
    sbLast := s;
End;

End.
