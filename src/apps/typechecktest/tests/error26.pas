// Error Test 26 - Record and array assignment
//
// A record or array is assigned whole as a copy (plans/structassign.md).
// A record takes only the same record type, a type that holds a file
// can't be assigned, a function can't return a record, and one side
// must start at a variable or a parameter: p^ := q^ has no declaration
// block to copy with. Nor has p^ passed by value. A pointer's target
// that is a dynamic array is one, and variables declared together with
// one record type share it.

Program StructAssign;

Type
    TRec = Record
        a : Integer;
        s : String;
    End;
    TOther = Record
        a : Integer;
        s : String;
    End;
    TOuter = Record
        sub : TRec;
        n : Integer;
    End;
    PRec = ^TRec;
    POuter = ^TOuter;
    TStat = Array[1..3] Of Integer;
    PStat = ^TStat;
    TDyn = Array Of Integer;
    PDyn = ^TDyn;
    TRecs = Array[1..3] Of TRec;
    TOthers = Array[1..3] Of TOther;
    TGrid = Array[1..2, 1..3] Of Integer;
    TWide = Array[1..2, 1..4] Of Integer;
    TFileRec = Record
        n : Integer;
        f : Text;
    End;
    TNested = Record
        inner : TFileRec;
    End;
    TFiles = Array[1..2] Of File Of Integer;
    Colors = (Red, Green, Blue);
    Shades = (Light, Mid, Dark);
    TNestedArr = Array[1..2] Of TNested;

Var
    i : Integer;
    r, r2 : TRec;
    other : TOther;
    o, o2 : TOuter;
    p, q : PRec;
    po, qo : POuter;
    sa, sb : TStat;
    pa, pb : PStat;
    d, d2 : TDyn;
    pd, pd2 : PDyn;
    x1, x2, x3 : Record
        a : Integer;
        s : String;
    End;
    recs : TRecs;
    others : TOthers;
    g1, g2 : TGrid;
    wide : TWide;
    fr1, fr2 : TFileRec;
    nr1, nr2 : TNested;
    fa1, fa2 : TFiles;
    na1, na2 : TNestedArr;
    c1, c2 : Array[1..3] Of Colors;
    sh : Array[1..3] Of Shades;

Function RetRec : TRec; Begin i := 1; (* $ExpectError 71 *) End;
Function RetOuter : TOuter; Begin i := 1; (* $ExpectError 71 *) End;

// Parameters, Var and value, can be assigned
Procedure Take(Var v : TRec; w : TRec);
Begin
    v := w;
    w := v;
    v := r;
    r := w;
End;

Procedure TakeArr(a : TStat);
Begin
    i := a[1];
End;

Begin
    // The same record type
    r := r2;
    r := r;
    o.sub := r;
    r := o.sub;
    o := o2;
    recs[1] := r;
    r := recs[2];
    recs[1] := recs[2];
    recs[1] := o.sub;
    x1 := x2;
    x3 := x1;
    x2.a := x3.a;
    x1 := r;                    (* $ExpectError 38 *)

    // A different record type, or not a record
    r := other;                 (* $ExpectError 38 *)
    other := r;                 (* $ExpectError 38 *)
    r := o;                     (* $ExpectError 38 *)
    o.sub := other;             (* $ExpectError 38 *)
    recs[1] := other;           (* $ExpectError 38 *)
    r := i;                     (* $ExpectError 38 *)
    r := 5;                     (* $ExpectError 38 *)
    r := sa;                    (* $ExpectError 38 *)
    sa := r;                    (* $ExpectError 38 *)

    // Arrays of records must hold the same record type
    recs := recs;
    recs := others;             (* $ExpectError 38 *)

    // Arrays of arrays must match at every level
    g1 := g2;
    g1[1] := g2[2];
    g1 := wide;                 (* $ExpectError 38 *)
    g1[1] := wide[1];           (* $ExpectError 38 *)

    // Arrays of enumerations must hold the same enumeration
    c1 := c2;
    c1 := sh;                   (* $ExpectError 38 *)

    // A type that holds a file, directly or nested
    fr1 := fr2;                 (* $ExpectError 38 *)
    nr1 := nr2;                 (* $ExpectError 38 *)
    nr1.inner := fr1;           (* $ExpectError 38 *)
    fa1 := fa2;                 (* $ExpectError 38 *)
    na1 := na2;                 (* $ExpectError 38 *)
    na1[1] := nr1;              (* $ExpectError 38 *)

    // A pointer's target to or from a variable
    p := @r;
    q := @r2;
    po := @o;
    qo := @o2;
    pa := @sa;
    pb := @sb;
    p^ := r;
    r := p^;
    po^.sub := r;
    r := po^.sub;
    pa^ := sa;
    sa := pb^;
    recs[1] := p^;
    p^ := recs[2];
    pd := @d;
    pd2 := @d2;
    d2 := pd^;
    pd^ := d2;
    i := pd^[0];
    sa := pd^;                  (* $ExpectError 72 *)
    pd^ := sa;                  (* $ExpectError 72 *)

    // But not from one pointer's target to another's
    p^ := q^;                   (* $ExpectError 88 *)
    po^.sub := qo^.sub;         (* $ExpectError 88 *)
    p^ := qo^.sub;              (* $ExpectError 88 *)
    pa^ := pb^;                 (* $ExpectError 88 *)
    pd^ := pd2^;                (* $ExpectError 88 *)

    Take(r, r2);

    // Passed by value, a pointer's target has no block either
    Take(p^, r);
    Take(r, recs[2]);
    Take(r, o.sub);
    Take(r, p^);                (* $ExpectError 88 *)
    Take(r, po^.sub);           (* $ExpectError 88 *)
    TakeArr(sa);
    TakeArr(pa^);               (* $ExpectError 88 *)
End.
