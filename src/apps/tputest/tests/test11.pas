(* Test 11 - An overlay unit
TPU 1 6 1 xxxx ad0f
USE system bf05
INT 209 c
COD a3
HDR UNIT test11 0 0 1
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
LOC LBL test11.0
PSH IWU 0
UIR
LOC LBL test11.3
PSH VDR 4 1 0
PSH IBS 1
ADD IBS 4 IBS 2 IBS 4
PSH VDW 4 1 0
SET IBS 4 IBS 4
RTS
LOC LBL test11.4
PSH VDR 4 2 0
PSH IBS 2
MUL IBS 4 IBS 2 IBS 4
PSH RET 
SET IBS 4 IBS 4
RTS
EOM IBU 0
*)

// $Overlay sets TPU_FLAG_OVERLAY in the TPU's flags, and the flag in the
// unit's type, so the interface's CRC differs from the same unit's
// without it. Code generation ignores it for now.

Unit Test11;

(* $Overlay *)

Interface

Var
  Hits : Integer;

Procedure Hit;
Function Doubled(n : Integer) : Integer;

Implementation

Procedure Hit;
Begin
  Hits := Hits + 1;
End;

Function Doubled(n : Integer) : Integer;
Begin
  Doubled := n * 2;
End;

End.
