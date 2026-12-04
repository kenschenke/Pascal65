(* Test 49 - Record and array assignment and passing by value
HDR PRG test49 0 200 b
IMP LIB system 22
   RRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRRR
NEW IWS 4
DIR LBL xxxxx
NEW IWS 4
DIR LBL xxxxx
NEW IWS 18
DIA LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
NEW IWS 36
DIA LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIA LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIA LBL xxxxx
NEW IWS 12
DIR LBL xxxxx
DIR LBL xxxxx
DIR LBL xxxxx
DIA LBL xxxxx
NEW IWS 1a
DIA LBL xxxxx
DIA LBL xxxxx
DIA LBL xxxxx
NEW IWS a
DIA LBL xxxxx
NEW IWS 6
DIA LBL xxxxx
NEW IWS 6
DIA LBL xxxxx
PSH IWU 0
PSH IWU 0
BRA LBL xxxxx
LOC LBL xxxxx
RTS
LOC LBL xxxxx
RTS
LOC LBL xxxxx
PSH VDR 14 2 1
PSH VDR 14 2 0
DCA LBL xxxxx IBS 2
PSH VDR 14 2 0
PSH VDR 14 2 1
DCA LBL xxxxx IBS 2
PSH VVR b 2 3
MEM IBS b
PSH VDW b 2 2
DCA LBL xxxxx IBS 85
PSH VDR b 2 2
PSH VVW b 2 3
DCA LBL xxxxx IBS 85
PUF IBS 2 LBL xxxxx
PSH VDR 14 2 0
DCC LBL xxxxx IBS 2
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
DCF LBL xxxxx IBS 2
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 14 2 1
DCC LBL xxxxx IBS 2
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
DCF LBL xxxxx IBS 2
POF IBS 0 IBS 0
PSH IBS 1
PSH VDR 14 2 1
PSH IBS 2
ADD IBS 3 IBS 3 IBS 3
SET IBS 4 IBS 2
RTS
LOC LBL xxxxx
PSH VDR 14 1 1
PSH VDR 14 1 0
DCA LBL xxxxx IBS 2
PSH VDR 14 1 0
PSH VDR 14 1 2
PSH IBS 2
ADD IBS 3 IBS 3 IBS 3
DCA LBL xxxxx IBS 2
PSH VDR 14 1 2
PSH IBS 2
ADD IBS 3 IBS 3 IBS 3
PSH VDR 14 1 0
DCA LBL xxxxx IBS 2
PSH VDR 14 1 0
PSH VDR b 1 4
PSH IBS 2
AIX IBS 2
DCA LBL xxxxx IBS 2
PSH VDR b 1 4
PSH VDR 4 1 a
AIX IBS 4
PSH VDR 14 1 0
DCA LBL xxxxx IBS 2
PSH VDR 14 1 0
PSH VDR b 1 3
PSH VDR 4 1 a
AIX IBS 4
PSH IBS 6
ADD IBS 3 IBS 3 IBS 3
PSH IBS 2
AIX IBS 2
DCA LBL xxxxx IBS 2
PSH VDR b 1 3
PSH IBS 2
AIX IBS 2
PSH IBS 2
ADD IBS 3 IBS 3 IBS 3
PSH VDR 14 1 0
DCA LBL xxxxx IBS 2
PSH VDR b 1 5
PSH VDR 4 1 a
AIX IBS 4
PSH VDR b 1 6
DCA LBL xxxxx IBS 5
PSH VDR b 1 6
PSH VDR b 1 5
PSH IBS 2
AIX IBS 2
DCA LBL xxxxx IBS 5
PSH VDR b 1 8
PSH VDW b 1 7
DCA LBL xxxxx IBS 85
PSH VDR 14 1 0
PSH VDR 1b 1 9
DCA LBL xxxxx IBS 2
PSH VDR 1b 1 9
PSH VDR 14 1 0
DCA LBL xxxxx IBS 2
PUF IBS 2 LBL xxxxx
PSH VDR b 1 4
PSH VDR 4 1 a
AIX IBS 4
DCC LBL xxxxx IBS 2
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
DCF LBL xxxxx IBS 2
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 14 1 2
PSH IBS 2
ADD IBS 3 IBS 3 IBS 3
DCC LBL xxxxx IBS 2
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
DCF LBL xxxxx IBS 2
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR b 1 5
PSH VDR 4 1 a
AIX IBS 4
DCC LBL xxxxx IBS 5
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
DCF LBL xxxxx IBS 5
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR b 1 3
PSH VDR 4 1 a
AIX IBS 4
PSH IBS 6
ADD IBS 3 IBS 3 IBS 3
PSH IBS 2
AIX IBS 2
DCC LBL xxxxx IBS 2
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
DCF LBL xxxxx IBS 2
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 14 1 0
DCC LBL xxxxx IBS 2
PSH VDR 14 1 1
PSH VDR b 1 7
DCC LBL xxxxx IBS 5
PSH VDW b 1 8
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
POP
DCF LBL xxxxx IBS 5
POP
DCF LBL xxxxx IBS 2
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 14 1 0
DCC LBL xxxxx IBS 2
PSH VDR b 1 4
PSH VDR 4 1 a
AIX IBS 4
PSH VDR b 1 7
DCC LBL xxxxx IBS 5
PSH VDW b 1 8
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
POP
DCF LBL xxxxx IBS 5
POP
DCF LBL xxxxx IBS 2
POF IBS 0 IBS 0
PUF IBS 2 LBL xxxxx
PSH VDR 14 1 0
DCC LBL xxxxx IBS 2
PSH VDR 14 1 2
PSH IBS 2
ADD IBS 3 IBS 3 IBS 3
PSH VDR b 1 7
DCC LBL xxxxx IBS 5
PSH VDW b 1 8
ASF IBS 2
JSR LBL xxxxx IBS 2 IBS 0
LOC LBL xxxxx
POP
DCF LBL xxxxx IBS 5
POP
DCF LBL xxxxx IBS 2
POF IBS 0 IBS 0
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 2
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 5 LBL xxxxx
   heap offset: 6
   low bound: 1
   high bound: 3
   elem size: 4
   elem type: 2
   elem label: xxxxx
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 12
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 16
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 20
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 24
   fields:
      offset: 2, RECORD, xxxxx
      offset: 6, ARRAY, xxxxx
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 2
   elem size: 24
   elem type: 2
   elem label: xxxxx
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 8
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 5 LBL xxxxx
   heap offset: 12
   low bound: 1
   high bound: 3
   elem size: 4
   elem type: 2
   elem label: xxxxx
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 18
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 22
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 26
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 6
   rec size: 24
   fields:
      offset: 2, RECORD, xxxxx
      offset: 6, ARRAY, xxxxx
DAT IBU 2 LBL xxxxx
   heap offset: 32
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 5 LBL xxxxx
   heap offset: 36
   low bound: 1
   high bound: 3
   elem size: 4
   elem type: 2
   elem label: xxxxx
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 42
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 46
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 50
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 30
   rec size: 24
   fields:
      offset: 2, RECORD, xxxxx
      offset: 6, ARRAY, xxxxx
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 3
   elem size: 4
   elem type: 2
   elem label: xxxxx
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 6
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 10
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 14
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 2
   elem size: 10
   elem type: 5
   elem label: xxxxx
   literals: 
   num literals: 0
DAT IBU 5 LBL xxxxx
   heap offset: 6
   low bound: 1
   high bound: 2
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 5 LBL xxxxx
   heap offset: 16
   low bound: 1
   high bound: 2
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 2
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 0
   high bound: -1
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 0
   high bound: -1
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 1
   high bound: 2
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 2 LBL xxxxx
   heap offset: 0
   rec size: 4
   fields:
      offset: 0, STRING
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 0
   high bound: -1
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
DAT IBU 5 LBL xxxxx
   heap offset: 0
   low bound: 0
   high bound: -1
   elem size: 2
   elem type: 0
   elem label: 
   literals: 
   num literals: 0
EOM IBU 0
*)

Program Test49;

Type
  Inner = Record
    s : String;
    n : Integer;
  End;
  InnerArr = Array[1..3] Of Inner;
  Outer = Record
    a : Integer;
    inner : Inner;
    list : InnerArr;
  End;
  OuterArr = Array[1..2] Of Outer;
  IntArr = Array[1..2] Of Integer;
  Grid = Array[1..2] Of IntArr;
  DynArr = Array Of Integer;

Var
  r : Inner;
  r2 : Inner;
  o : Outer;
  ol : OuterArr;
  ra : InnerArr;
  aa : Grid;
  ia : IntArr;
  d : DynArr;
  d2 : DynArr;
  p : ^Inner;
  i : Integer;

Procedure Take(v : Inner);
Begin
End;

Procedure TakeA(v : IntArr);
Begin
End;

Procedure Params(v : Inner; Var w : Inner; dv : DynArr; Var dw : DynArr);
Begin
  v := w;               // a value parameter and a Var parameter
  w := v;
  dv := dw;             // dynamic array parameters
  dw := dv;
  Take(v);              // parameters passed by value
  Take(w);
  w.n := 1;             // a field through a Var parameter
End;

Begin
  r := r2;              // variables
  o.inner := r;         // a field
  r := o.inner;
  ra[2] := r;           // an element
  r := ra[i];
  ol[i].list[2] := r;   // a nested path
  r := ol[2].inner;
  ia := aa[i];          // an element that is an array
  aa[2] := ia;
  d := d2;              // dynamic arrays
  p^ := r;              // from the right's block
  r := p^;
  Take(ra[i]);          // passed by value
  Take(o.inner);
  TakeA(aa[i]);
  Take(ol[i].list[2]);
  Params(r, r2, d, d2);
  Params(r, ra[i], d, d2); // an element and a field by Var
  Params(r, o.inner, d, d2);
End.
