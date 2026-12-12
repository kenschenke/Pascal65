(* Test 12 - A program that uses an overlay unit loaded from its TPU
HDR PRG test12 0 200 0
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
IMP TPU test11
FRM test11 1
OIC LBL test11.0
BRA LBL xxxxx
LOC LBL xxxxx
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL test11.3 IBS 2 IBS 2
LOC LBL xxxxx
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 4 1 0 test11
ASF IBS 2
JSR LBL test11.4 IBS 2 IBS 2
LOC LBL xxxxx
POP
POF IBS 1 IBS 0
PSH VDW 4 1 0 test11
SET IBS 4 IBS 4
SFH IBS 80 IBS 0
PSH VDR 4 1 0 test11
PSH IBS 0
PSH IBS ff
OUT IBS 4
ONL
SFH IBS 0 IBS 0
EOM IBU 0
TPU 1 8 1 xxxx ad0f
USE system bf05
INT 209 c
COD a3
HDR OVL test11 0 0 1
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

// A call into an overlay unit from outside it is an overlay call (JSR's
// third operand 2), and the startup calls its init block with OIC.

Program Test12;

Uses Test11;

Begin
  Hit;
  Hits := Doubled(Hits);
  Writeln(Hits);
End.
