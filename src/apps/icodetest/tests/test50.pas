(* Test 50 - A named constant over 16 bits plus a Word is a Cardinal
HDR PRG test50 0 200 3
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
PSH ILS ff80000
PSH IWU 0
PSH ILS 0
BRA LBL xxxxx
LOC LBL xxxxx
PSH IBS 5
PSH RET 
SET IBS 3 IBS 2
RTS
LOC LBL xxxxx
PSH ILS ff80000
PSH VDR 3 1 1
ADD IBS 5 IBS 3 IBS 5
PSH VDW 5 1 2
SET IBS 5 IBS 5
PSH VDR 3 1 1
PSH ILS ff80000
ADD IBS 3 IBS 5 IBS 5
PSH VDW 5 1 2
SET IBS 5 IBS 5
PSH ILS ff80000
PUF IBS 2 LBL xxxxx
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
POF IBS 1 IBS 0
ADD IBS 5 IBS 3 IBS 5
PSH VDW 5 1 2
SET IBS 5 IBS 5
PSH ILS ff80000
PSH VDR 3 1 1
ADD IBS f IBS 3 IBS 5
PSH VDW 5 1 2
SET IBS 5 IBS 5
PSH ILS ff80000
PSH VDR 3 1 1
SUB IBS 5 IBS 3 IBS 5
PSH VDW 5 1 2
SET IBS 5 IBS 5
EOM IBU 0
*)

Program Test50;

Const
    Big = $FF80000;

Var
    w : Word;
    c : Cardinal;

Function GetW : Word;
Begin
    GetW := 5;
End;

Begin
    c := Big + w;
    c := w + Big;
    c := Big + GetW;
    c := $FF80000 + w;
    c := Big - w;
End.
