Program RecAssign;

// Tests whole-record assignment (plans/structassign.md). The target gets
// a copy of the source that shares nothing with it, so each case checks
// the copy, then changes the source and checks the target didn't change.
// The records hold strings, a static array of strings and a nested
// record with a string, which a shallow copy would share. This program
// has variables, locals, parameters, fields and elements; recassignb has
// the rest, with the leak loops. arrassign and arrassignb test arrays.

Type
    TInner = Record
        s : String;
        n : Integer;
    End;
    TRec = Record
        id : Integer;
        name : String;
        vals : Array[1..3] Of Integer;
        tags : Array[1..2] Of String;
        inner : TInner;
    End;
    TRecList = Array[1..4] Of TRec;
    TOuter = Record
        a : Integer;
        r : TRec;
        list : TRecList;
    End;

Var
    anyErrors : Boolean;
    errList : String;
    i : Integer;
    ra, rb, rc : TRec;
    inr : TInner;
    list : TRecList;
    outer : TOuter;
    // Declared together, with one record type
    x1, x2, x3 : Record
        n : Integer;
        s : String;
        in2 : TInner;
    End;

Procedure Error(num : Integer);
Begin
    Writeln('RecAssign (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

Procedure ReportFailure;
Var
    f : Text;
    acc : String;
Begin
    // Keep entries from earlier tests
    acc := '';
    Assign(f, 'testfailed');
    Reset(f);
    If IOResult = 0 Then Readln(f, acc);
    Close(f);
    If Length(acc) < 150 Then acc := acc + 'recassign:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

// Fills a record with values made from id and tag
Procedure Fill(Var r : TRec; id : Integer; tag : String);
Begin
    r.id := id;
    r.name := tag + 'name';
    r.vals[1] := id + 1;
    r.vals[2] := id + 2;
    r.vals[3] := id + 3;
    r.tags[1] := tag + 'one';
    r.tags[2] := tag + 'two';
    r.inner.s := tag + 'inner';
    r.inner.n := id * 2;
End;

// Checks every field of a record Fill filled with id and tag
Function IsRec(Var r : TRec; id : Integer; tag : String) : Boolean;
Var
    ok : Boolean;
Begin
    ok := (r.id = id) And (r.vals[1] = id + 1) And (r.vals[2] = id + 2);
    ok := ok And (r.vals[3] = id + 3) And (r.inner.n = id * 2);
    ok := ok And (CompareStr(r.name, tag + 'name') = 0);
    ok := ok And (CompareStr(r.tags[1], tag + 'one') = 0);
    ok := ok And (CompareStr(r.tags[2], tag + 'two') = 0);
    ok := ok And (CompareStr(r.inner.s, tag + 'inner') = 0);
    IsRec := ok;
End;

// Changes every field that owns memory, and the others
Procedure Change(Var r : TRec);
Begin
    r.id := r.id + 1000;
    r.name := 'changed';
    r.vals[2] := -1;
    r.tags[1] := 'changed1';
    r.tags[2] := 'changed2';
    r.inner.s := 'changedinner';
    r.inner.n := -2;
End;

Procedure TestVariables;
Begin
    Fill(ra, 1, 'a');
    Fill(rb, 2, 'b');
    ra := rb;
    If Not IsRec(ra, 2, 'b') Then Error(1);
    Change(rb);
    If Not IsRec(ra, 2, 'b') Then Error(2);
    // And the other way: changing the target leaves the source
    Fill(rb, 3, 'c');
    ra := rb;
    Change(ra);
    If Not IsRec(rb, 3, 'c') Then Error(3);
    // A record whose strings are empty
    Fill(ra, 4, 'd');
    rb.name := '';
    rb.tags[1] := '';
    rb.tags[2] := '';
    rb.inner.s := '';
    ra := rb;
    If Length(ra.name) + Length(ra.tags[1]) <> 0 Then Error(4);
    If Length(ra.tags[2]) + Length(ra.inner.s) <> 0 Then Error(5);
    // A nested record alone
    ra.inner.s := 'inner1';
    ra.inner.n := 11;
    inr := ra.inner;
    ra.inner.s := 'inner2';
    If (CompareStr(inr.s, 'inner1') <> 0) Or (inr.n <> 11) Then Error(6);
End;

Procedure TestLocals;
Var
    t, u : TRec;
Begin
    Fill(u, 10, 'loc');
    t := u;
    Change(u);
    If Not IsRec(t, 10, 'loc') Then Error(10);
    // A local from a global and a global from a local
    Fill(rc, 11, 'glob');
    t := rc;
    Change(rc);
    If Not IsRec(t, 11, 'glob') Then Error(11);
    rc := t;
    Change(t);
    If Not IsRec(rc, 11, 'glob') Then Error(12);
End;

// t is the caller's record
Procedure AssignVar(Var t : TRec; Var s : TRec);
Begin
    t := s;
End;

// v is the routine's own copy
Procedure AssignValue(v : TRec);
Begin
    If Not IsRec(v, 20, 'val') Then Error(20);
    v := rb;
    If Not IsRec(v, 21, 'other') Then Error(21);
    Change(v);
End;

Procedure TestParams;
Begin
    Fill(ra, 0, 'x');
    Fill(rb, 22, 'var');
    AssignVar(ra, rb);
    If Not IsRec(ra, 22, 'var') Then Error(22);
    Change(rb);
    If Not IsRec(ra, 22, 'var') Then Error(23);
    // A Var parameter as the source
    Fill(rb, 24, 'src');
    AssignVar(list[3], rb);
    AssignVar(rc, list[3]);
    Change(list[3]);
    If Not IsRec(rc, 24, 'src') Then Error(24);
    // A value parameter as the target
    Fill(ra, 20, 'val');
    Fill(rb, 21, 'other');
    AssignValue(ra);
    If Not IsRec(ra, 20, 'val') Then Error(25);
    If Not IsRec(rb, 21, 'other') Then Error(26);
End;

Procedure TestFieldsAndElements;
Begin
    // An element target (list[i] := item) and an element source
    For i := 1 To 4 Do Begin
        Fill(ra, 30 + i, WriteStr('e', i));
        list[i] := ra;
    End;
    Change(ra);
    For i := 1 To 4 Do
        If Not IsRec(list[i], 30 + i, WriteStr('e', i)) Then Error(30);
    ra := list[2];
    Change(list[2]);
    If Not IsRec(ra, 32, 'e2') Then Error(31);
    If Not IsRec(list[3], 33, 'e3') Then Error(32);
    // A field target and a field source
    outer.a := 99;
    Fill(rb, 34, 'fld');
    outer.r := rb;
    Change(rb);
    If Not IsRec(outer.r, 34, 'fld') Then Error(33);
    rc := outer.r;
    Change(outer.r);
    If Not IsRec(rc, 34, 'fld') Then Error(34);
    If outer.a <> 99 Then Error(35);
    // An element to a field and a field to an element
    outer.r := list[4];
    list[1] := outer.r;
    Change(outer.r);
    If Not IsRec(list[1], 34, 'e4') Then Error(36);
    If Not IsRec(list[4], 34, 'e4') Then Error(37);
    // A nested path: an element of an array in a record, and a record
    // in a record in it
    Fill(ra, 38, 'deep');
    outer.list[2] := ra;
    Change(ra);
    If Not IsRec(outer.list[2], 38, 'deep') Then Error(38);
    inr := outer.list[2].inner;
    outer.list[3].inner := inr;
    inr.s := 'gone';
    If CompareStr(outer.list[3].inner.s, 'deepinner') <> 0 Then Error(39);
    If outer.list[3].inner.n <> 76 Then Error(40);
    list[2].inner := outer.list[3].inner;
    outer.list[3].inner.s := 'gone';
    If CompareStr(list[2].inner.s, 'deepinner') <> 0 Then Error(41);
    If Not IsRec(outer.list[2], 38, 'deep') Then Error(42);
    // The others in the array are left alone
    If Not IsRec(list[3], 33, 'e3') Then Error(43);
End;

// Records declared together share their type, written out in place
Procedure TestAnonymous;
Begin
    x2.n := 91;
    x2.s := 'anon';
    x2.in2.s := 'anoninner';
    x2.in2.n := 92;
    x1 := x2;
    x2.s := 'gone';
    x2.in2.s := 'gone';
    If (x1.n <> 91) Or (CompareStr(x1.s, 'anon') <> 0) Then Error(50);
    If CompareStr(x1.in2.s, 'anoninner') <> 0 Then Error(51);
    If x1.in2.n <> 92 Then Error(52);
    x3 := x1;
    x1.n := 0;
    If (x3.n <> 91) Or (CompareStr(x3.s, 'anon') <> 0) Then Error(53);
    inr := x3.in2;
    If CompareStr(inr.s, 'anoninner') <> 0 Then Error(54);
End;

Begin
    Writeln('Running record assignment tests');

    anyErrors := false;
    errList := '';

    TestVariables;
    TestLocals;
    TestParams;
    TestFieldsAndElements;
    TestAnonymous;

    If anyErrors Then ReportFailure;
End.
