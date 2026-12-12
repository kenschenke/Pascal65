(* Test 13 - An overlay unit that calls another overlay unit
TPU 1 8 1 xxxx 7970
USE system bf05
USE test11 ad0f
INT 1c2 a
COD 1e0
HDR OVL test13 0 0 0
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
IMP TPU test11
FRM test11 1
LOC LBL test13.0
UIR
LOC LBL xxxxx
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL test11.3 IBS 2 IBS 2
LOC LBL xxxxx
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL test11.3 IBS 2 IBS 2
LOC LBL xxxxx
POF IBS 0 IBS 0
RTS
LOC LBL test13.3
PSH VDR 4 1 0 test11
PSH RET 
SET IBS 4 IBS 4
RTS
LOC LBL test13.2
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL test13.3 IBS 2 IBS 0
LOC LBL xxxxx
POF IBS 1 IBS 0
ASF IBS 2
JSR LBL test11.4 IBS 2 IBS 2
LOC LBL xxxxx
POP
POF IBS 1 IBS 0
PSH VDW 4 1 0 test11
SET IBS 4 IBS 4
RTS
EOM IBU 0
*)

// A call to another overlay unit's routine (Hit, Doubled) goes through
// the overlay manager (JSR's third operand 2). A call to the unit's own
// routine, in its interface (Count) or not (Twice), is a plain call.

Unit Test13;

(* $Overlay *)

Interface

Uses Test11;

Procedure Both;
Function Count : Integer;

Implementation

Procedure Twice;
Begin
  Hit;
  Hit;
End;

Function Count : Integer;
Begin
  Count := Hits;
End;

Procedure Both;
Begin
  Twice;
  Hits := Doubled(Count);
End;

End.
