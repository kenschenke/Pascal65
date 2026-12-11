(* Test 51 - Constants are read as their values
HDR PRG test51 0 200 16
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
IMP UNIT icunit6
IMP LIB iclib2 2
   RR
FRM icunit6 4
FRM iclib2 2
PSH IBS c8
PSH IBS 9c
PSH IWU c350
PSH IWU cfc7
PSH ILS 186a0
PSH ILS fffe7960
PSH CHR z
PSH BOO 0
PSH FLT 2.5
NEG IBS 7
PSH IBS 5
SST STR Hello
SST STR 
PSH IBS 0
PSH IBS 0
PSH IWU 0
PSH IWU 0
PSH ILS 0
PSH ILS 0
PSH CHR 
PSH BOO 0
PSH FLT 
SST ILS 0
UIC LBL icunit6.0
PSH IWU 3e8
SST STR lib
BRA LBL xxxxx
LOC LBL xxxxx
PSH IBS 2a
PSH IBS 2a
PSH VDW 4 1 f
SET IBS 4 IBS 1
POP
RTS
LOC LBL xxxxx
PSH IBS c8
PSH VDW 1 1 c
SET IBS 1 IBS 1
PSH IBS 9c
PSH VDW 2 1 d
SET IBS 2 IBS 2
PSH IWU c350
PSH VDW 3 1 e
SET IBS 3 IBS 3
PSH IWU cfc7
PSH VDW 4 1 f
SET IBS 4 IBS 4
PSH ILS 186a0
PSH VDW 5 1 10
SET IBS 5 IBS 5
PSH ILS fffe7960
PSH VDW 6 1 11
SET IBS 6 IBS 6
PSH CHR z
PSH VDW 9 1 12
SET IBS 9 IBS 9
PSH BOO 0
PSH VDW 8 1 13
SET IBS 8 IBS 8
PSH FLT 2.5
NEG IBS 7
PSH VDW 7 1 14
SET IBS 7 IBS 7
PSH IBS 5
PSH VDW 2 1 d
SET IBS 2 IBS 2
PSH PST Hello
PSH VDW 15 1 15
SET IBS 15 IBS 15
PSH PST Hello
PSH VDR 15 1 15
CCT IBS 15 IBS 15
PSH VDW 15 1 15
SET IBS 15 IBS 16
PSH VDR 15 1 15
PSH PST Hello
CCT IBS 15 IBS 15
PSH VDW 15 1 15
SET IBS 15 IBS 16
PSH PST 
PSH VDW 15 1 15
SET IBS 15 IBS 15
PUF IBS 2 LBL xxxxx
PSH PST Hello
SCV IBS 15
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
DEL
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH PST Hello
SCV IBS 15
ASF IBS 2
JSR LBL system.15 IBS 2 IBS 1
LOC LBL xxxxx
DEL
POF IBS 1 IBS 0
PSH VDW 4 1 f
SET IBS 4 IBS 1
PSH IBS 2
PSH PST Hello
SSR
PSH VDW 9 1 12
SET IBS 9 IBS 9
PSH PST Hello
PSH VDR 15 1 15
LST IBS 15 IBS 15
PSH VDW 8 1 13
SET IBS 8 IBS 8
SFH IBS 80 IBS 0
PSH PST Hello
PSH IBS 0
PSH IBS ff
OUT IBS 15
PSH IBS c8
PSH IBS 0
PSH IBS ff
OUT IBS 1
ONL
SFH IBS 0 IBS 0
SFH IBS 81 IBS 0
PSH PST Hello
PSH IBS 0
PSH IBS ff
OUT IBS 15
PSH IWU cfc7
PSH IBS 0
PSH IBS ff
OUT IBS 4
FSO
SFH IBS 0 IBS 0
PSH VDW 15 1 15
SET IBS 15 IBS 16
PSH IBS 7
PSH IWU 3e8
ADD IBS 1 IBS 3 IBS 5
PSH VDW 4 1 f
SET IBS 4 IBS 5
PSH PST unit
PSH PST lib
CCT IBS 15 IBS 15
PSH VDW 15 1 15
SET IBS 15 IBS 16
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL icunit6.3 IBS 2 IBS 0
LOC LBL xxxxx
POF IBS 0 IBS 0
EOM IBU 0
HDR UNIT icunit6 0 0 4
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
LOC LBL icunit6.0
PSH IBS 7
SST STR unit
PSH IWU 0
PSH IWU 12c
UIR
LOC LBL icunit6.3
PSH IBS 7
PSH IWU 12c
ADD IBS 1 IBS 3 IBS 5
PSH VDW 4 1 2
SET IBS 4 IBS 5
SFH IBS 80 IBS 0
PSH PST unit
PSH IBS 0
PSH IBS ff
OUT IBS 15
ONL
SFH IBS 0 IBS 0
RTS
EOM IBU 0
*)

// Each kind of constant, a String constant in each use, a routine's own
// constant and a unit's and a library's. A constant is read as its
// literal, with its own type: a String constant's literal (PST) has its
// length first, so it is read as a String.

Program Test51;

Uses IcUnit6, IcLib2;

Const
  ByteC = 200;
  ShortC = -100;
  WordC = 50000;
  IntC = -12345;
  CardC = 100000;
  LongC = -100000;
  CharC = 'z';
  BoolC = False;
  RealC = -2.5;
  PlusC = +5;
  StrC = 'Hello';
  EmptyC = '';

Var
  b : Byte;
  si : ShortInt;
  w : Word;
  i : Integer;
  c : Cardinal;
  l : LongInt;
  ch : Char;
  f : Boolean;
  r : Real;
  s : String;

Procedure TakeStr(t : String);
Const
  LocalC = 42;
Begin
  i := LocalC;
End;

Begin
  b := ByteC;
  si := ShortC;
  w := WordC;
  i := IntC;
  c := CardC;
  l := LongC;
  ch := CharC;
  f := BoolC;
  r := RealC;
  si := PlusC;
  s := StrC;
  s := StrC + s;
  s := s + StrC;
  s := EmptyC;
  TakeStr(StrC);
  i := Length(StrC);
  ch := StrC[2];
  f := StrC < s;
  Writeln(StrC, ByteC);
  s := WriteStr(StrC, IntC);
  i := UnitByte + LibWord;
  s := UnitStr + LibStr;
  UnitShow;
End.
