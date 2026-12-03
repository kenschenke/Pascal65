// An overlay unit for ovlstr.pas. Its string literals are in its overlay,
// and it passes some to OvlSB, whose code replaces them in the window.

Unit OvlSA;

(* $Overlay *)

Interface

Var
    saName : String = 'sa name';

Function SAEcho : String;
Function SAWrap(s : String) : String;
Function SALit : String;
Function SAMix : String;
Procedure SAKeep;
Function SALen : Integer;
Function SAUp(s : String) : String;

Implementation

Uses OvlSB;

Function SAEcho : String;
Begin
    SAEcho := SBEcho('literal in sa');
End;

Function SAWrap(s : String) : String;
Begin
    SAWrap := SBWrap(s) + '!';
End;

Function SALit : String;
Begin
    SALit := 'from sa';
End;

// String results from both overlays, joined in this one
Function SAMix : String;
Begin
    SAMix := SALit + SBLit + SALit;
End;

Procedure SAKeep;
Begin
    SBKeep('kept by sa');
End;

Function SALen : Integer;
Begin
    SALen := SBLen('twelve chars');
End;

Function SAUp(s : String) : String;
Begin
    SAUp := UpCase(s);
End;

End.
