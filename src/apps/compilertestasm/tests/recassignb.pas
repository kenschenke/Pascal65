Program RecAssignB;

// Tests whole-record assignment (plans/structassign.md), with recassign:
// a swap through a temporary, self-assignment, assignment through a
// pointer, records passed by value from an element, a field and a
// parameter, and thousands of assignments and copies, which run out of
// memory if one leaks.

Const
    Loops = 2000;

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
    TRecPtr = ^TRec;

Var
    anyErrors : Boolean;
    errList : String;
    i : Integer;
    ra, rb, rc : TRec;
    list : TRecList;
    outer : TOuter;
    p : TRecPtr;

Procedure Error(num : Integer);
Begin
    Writeln('RecAssignB (', num, ')');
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
    If Length(acc) < 150 Then acc := acc + 'recassignb:' + errList + '; ';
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

// t is the caller's record
Procedure AssignVar(Var t : TRec; Var s : TRec);
Begin
    t := s;
End;

Procedure TestSwap;
Var
    tmp : TRec;
Begin
    Fill(list[1], 50, 'first');
    Fill(list[2], 51, 'second');
    tmp := list[1];
    list[1] := list[2];
    list[2] := tmp;
    If Not IsRec(list[1], 51, 'second') Then Error(50);
    If Not IsRec(list[2], 50, 'first') Then Error(51);
    Change(tmp);
    If Not IsRec(list[2], 50, 'first') Then Error(52);
    // A sort's swap, in a loop
    For i := 1 To 4 Do Fill(list[i], 60 - i, WriteStr('s', i));
    For i := 1 To 2 Do Begin
        tmp := list[i];
        list[i] := list[5 - i];
        list[5 - i] := tmp;
    End;
    For i := 1 To 4 Do
        If Not IsRec(list[i], 55 + i, WriteStr('s', 5 - i)) Then Error(53);
End;

Procedure TestSelf;
Begin
    Fill(ra, 70, 'self');
    ra := ra;
    If Not IsRec(ra, 70, 'self') Then Error(70);
    Fill(list[2], 71, 'selfel');
    i := 2;
    list[i] := list[2];
    If Not IsRec(list[2], 71, 'selfel') Then Error(71);
    outer.r := outer.r;
    AssignVar(ra, ra);
    If Not IsRec(ra, 70, 'self') Then Error(72);
End;

Procedure TestPointers;
Begin
    // Through a pointer to a variable: the variable's block is copied
    p := @ra;
    Fill(rb, 80, 'ptr');
    p^ := rb;
    Change(rb);
    If Not IsRec(ra, 80, 'ptr') Then Error(80);
    rc := p^;
    Change(ra);
    If Not IsRec(rc, 80, 'ptr') Then Error(81);
    p^.inner := rc.inner;
    rc.inner.s := 'gone';
    If CompareStr(ra.inner.s, 'ptrinner') <> 0 Then Error(82);
End;

// v is a copy of the argument: changing it leaves the caller's
Procedure Take(v : TRec; id : Integer; tag : String; num : Integer);
Begin
    If Not IsRec(v, id, tag) Then Error(num);
    Change(v);
End;

Procedure TakeInner(v : TInner; s : String; num : Integer);
Begin
    If CompareStr(v.s, s) <> 0 Then Error(num);
    v.s := 'gone';
End;

// Passes its own parameters on by value
Procedure Relay(v : TRec; Var w : TRec);
Begin
    Take(v, 90, 'rel', 90);
    If Not IsRec(v, 90, 'rel') Then Error(91);
    Take(w, 92, 'relv', 92);
    If Not IsRec(w, 92, 'relv') Then Error(93);
End;

Procedure TestByValue;
Begin
    Fill(ra, 90, 'rel');
    Fill(rb, 92, 'relv');
    Relay(ra, rb);
    If Not IsRec(ra, 90, 'rel') Then Error(94);
    If Not IsRec(rb, 92, 'relv') Then Error(95);
    // From an element, a field and a nested path
    For i := 1 To 4 Do Fill(list[i], 95 + i, WriteStr('v', i));
    i := 3;
    Take(list[i], 98, 'v3', 96);
    If Not IsRec(list[3], 98, 'v3') Then Error(97);
    Fill(outer.r, 99, 'of');
    Take(outer.r, 99, 'of', 98);
    If Not IsRec(outer.r, 99, 'of') Then Error(99);
    Fill(outer.list[2], 100, 'ol');
    Take(outer.list[2], 100, 'ol', 100);
    If Not IsRec(outer.list[2], 100, 'ol') Then Error(101);
    TakeInner(outer.r.inner, 'ofinner', 102);
    TakeInner(list[i].inner, 'v3inner', 103);
    If CompareStr(list[3].inner.s, 'v3inner') <> 0 Then Error(104);
    If CompareStr(outer.r.inner.s, 'ofinner') <> 0 Then Error(105);
End;

// Thousands of assignments and copies: each frees the target's strings
// and makes new ones, so a leak runs the heap out
Procedure TestLeaks;
Var
    t : TRec;
Begin
    Fill(rb, 110, 'leak');
    For i := 1 To Loops Do Begin
        ra := rb;
        t := ra;
        list[(i Mod 4) + 1] := t;
        outer.r := list[(i Mod 4) + 1];
        outer.r.inner := rb.inner;
    End;
    If Not IsRec(ra, 110, 'leak') Then Error(110);
    If Not IsRec(outer.r, 110, 'leak') Then Error(111);
    For i := 1 To Loops Do Take(list[2], 110, 'leak', 112);
    For i := 1 To Loops Do Take(outer.r, 110, 'leak', 113);
    For i := 1 To Loops Do TakeInner(outer.r.inner, 'leakinner', 114);
End;

Begin
    Writeln('Running record assignment tests B');

    anyErrors := false;
    errList := '';

    TestSwap;
    TestSelf;
    TestPointers;
    TestByValue;
    TestLeaks;

    If anyErrors Then ReportFailure;
End.
