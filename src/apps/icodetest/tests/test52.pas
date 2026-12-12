(* Test 52 - A library's record and array Var parameters
HDR PRG test52 0 200 5
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
IMP LIB iclib 7
   RRVVVRR
FRM iclib 3
NEW IWS 4
DIR LBL xxxxx
NEW IWS c
DIA LBL xxxxx
NEW IWS 10
DIA LBL xxxxx
DIR LBL xxxxx
NEW IWS e
DIR LBL xxxxx
DIR LBL xxxxx
DIA LBL xxxxx
NEW IWS 1e
DIA LBL xxxxx
DIA LBL xxxxx
DIA LBL xxxxx
PSH IWU 0
SSP LBL iclib.2
PSH ILS 0
SSP LBL iclib.3
NEW IWS 4
DIR LBL xxxxx
SSP LBL iclib.4
BRA LBL xxxxx
LOC LBL xxxxx
PUF IBS 2 LBL xxxxx
PSH VDR 14 2 0
PSH VDR b 2 1
ASF IBS 2
JSR LBL iclib.6 IBS 2 IBS 1
LOC LBL xxxxx
POP
POP
POF IBS 0 IBS 0
RTS
LOC LBL xxxxx
PUF IBS 2 LBL xxxxx
PSH VDR 14 1 0
PSH VDR b 1 1
ASF IBS 2
JSR LBL iclib.6 IBS 2 IBS 1
LOC LBL xxxxx
POP
POP
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 14 1 2
PSH VDR 14 1 2
PSH IBS 4
ADD IBS 3 IBS 3 IBS 3
ASF IBS 2
JSR LBL iclib.6 IBS 2 IBS 1
LOC LBL xxxxx
POP
POP
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR b 1 3
PSH IBS 2
AIX IBS 2
PSH VDR b 1 4
PSH IBS 1
AIX IBS 2
ASF IBS 2
JSR LBL iclib.6 IBS 2 IBS 1
LOC LBL xxxxx
POP
POP
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 14 1 2 iclib
PSH VDR b 1 1
ASF IBS 2
JSR LBL iclib.6 IBS 2 IBS 1
LOC LBL xxxxx
POP
POP
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 14 1 0
PSH VDR b 1 1
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
POP
POP
POF IBS 0 IBS 0
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 3
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
DAT IBU 5 LBL xxxxx
   heap offset: 4
   low bound: 1
   high bound: 3
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 16
   fields:
      offset: 0, RECORD, xxxxx
      offset: 4, ARRAY, xxxxx
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 2
   elem size: 4
   elem type: 2
   elem label: xxxxx
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 6
   rec size: 4
DAT IBU 2 LBL xxxxx
   heap offset: 10
   rec size: 4
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 2
   elem size: 12
   elem type: 5
   elem label: xxxxx
   literals: 
   num literals: 0
DAT IBU 5 LBL xxxxx
   heap offset: 6
   low bound: 1
   high bound: 3
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 5 LBL xxxxx
   heap offset: 18
   low bound: 1
   high bound: 3
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 3
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
EOM IBU 0
*)

// A library's Var parameter of a record or static array is passed its
// data's address (isRead 1), as a Pascal routine's is, whatever names it:
// a variable, a field, an element, the library's own variable or a Var
// parameter passed on.

Program Test52;

Uses IcLib;

Type
  Holder = Record
    r : LibRec;
    a : LibArr;
  End;

Var
  r : LibRec;
  a : LibArr;
  h : Holder;
  rs : Array[1..2] Of LibRec;
  ars : Array[1..2] Of LibArr;

Procedure PassOn(Var pr : LibRec; Var pa : LibArr);
Begin
  LibVar(pr, pa);
End;

Begin
  LibVar(r, a);
  LibVar(h.r, h.a);
  LibVar(rs[2], ars[1]);
  LibVar(LibPt, a);
  PassOn(r, a);
End.
