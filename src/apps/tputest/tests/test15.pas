(* Test 15 - Routine addresses in an overlay unit
TPU 1 8 1 xxxx fdf7
USE system bf05
USE test11 ad0f
INT 2ee 13
COD 12b
HDR OVL test15 0 0 3
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
IMP TPU test11
FRM test11 1
LOC LBL test15.0
PSH ILS 0
PSH ILS 0
PSH ILS 0
UIR
LOC LBL xxxxx
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL test11.3 IBS 2 IBS 2
LOC LBL xxxxx
POF IBS 0 IBS 0
RTS
LOC LBL test15.5
PRP LBL xxxxx IBS 2 IBS 2
PSH VDW 1e 1 0
SET IBS 1e IBS 1d
PRP LBL test15.5 IBS 2 IBS 2
PSH VDW 1e 1 1
SET IBS 1e IBS 1d
PRP LBL test11.3 IBS 2 IBS 2
PSH VDW 1e 1 2
SET IBS 1e IBS 1d
RTS
EOM IBU 0
*)

// @ of an overlay routine has ICODE_CALL_OVERLAY as PRP's third operand,
// wherever it is: of the unit's own private routine (Own), of its own
// interface routine (Fill) and of another overlay unit's (Hit). Code
// generation makes each a thunk (ovlmgr.inc in linkerasm).

Unit Test15;

(* $Overlay *)

Interface

Uses Test11;

Type
  Proc = Procedure;

Var
  p, q, r : Proc;

Procedure Fill;

Implementation

Procedure Own;
Begin
  Hit;
End;

Procedure Fill;
Begin
  p := @Own;
  q := @Fill;
  r := @Hit;
End;

End.
