(* Test 14 - A resident unit that calls overlay units
TPU 1 7 0 xxxx b729
USE system bf05
USE test11 ad0f
USE test13 7970
INT e4 5
COD 145
HDR UNIT test14 0 0 0
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
IMP TPU test11
IMP TPU test13
FRM test11 1
LOC LBL test14.0
UIR
LOC LBL xxxxx
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL test11.3 IBS 2 IBS 2
LOC LBL xxxxx
POF IBS 0 IBS 0
RTS
LOC LBL test14.2
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL test13.2 IBS 2 IBS 2
LOC LBL xxxxx
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
POF IBS 0 IBS 0
RTS
EOM IBU 0
*)

// A resident unit's calls into overlay units (Both, Hit) go through the
// overlay manager. Its call to its own routine (Again) is a plain call.

Unit Test14;

Interface

Procedure Run;

Implementation

Uses Test11, Test13;

Procedure Again;
Begin
  Hit;
End;

Procedure Run;
Begin
  Both;
  Again;
End;

End.
