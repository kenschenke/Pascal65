(* Test 17 - A program that uses constants loaded from a TPU and a header
HDR PRG test17 0 200 3
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
IMP TPU test16
IMP LIB sound 21
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
PSH IBS 0
PSH IWU 0
SST ILS 0
UIC LBL test16.0
BRA LBL xxxxx
LOC LBL xxxxx
PSH IBS c8
PSH VDW 1 1 0
SET IBS 1 IBS 1
PSH IWU ea60
PSH VDW 3 1 1
SET IBS 3 IBS 3
PSH PST hello
PSH VDW 15 1 2
SET IBS 15 IBS 15
PSH IBS 20
PSH VDW 1 1 0
SET IBS 1 IBS 1
EOM IBU 0
TPU 1 8 0 xxxx 64af
USE system bf05
INT 9e6 41
COD 72
HDR UNIT test16 0 0 0
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
LOC LBL test16.0
UIR
LOC LBL test16.2
PSH IWU 3e8
PSH IBS 2
MUL IBS 3 IBS 1 IBS 5
PSH RET 
SET IBS 3 IBS 5
RTS
EOM IBU 0
*)

// Test16 is loaded from the TPU test 16 wrote, and Sound from sound.hdr,
// a header written before constants shared their types (files in the
// Makefile), so each of its constants has a type record of its own. The
// loader gives each constant its kind's shared type (checkconst.s).

Program Test17;

Uses Test16, Sound;

Var
    b : Byte;
    w : Word;
    s : String;

Begin
    b := B2;
    w := W2;
    s := St2;
    b := WaveSaw;
End.
