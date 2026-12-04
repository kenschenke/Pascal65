Program ArrAssign;

// Tests whole-array assignment of static arrays (plans/structassign.md).
// The target gets a copy of the source, in place, that shares nothing
// with it, so each case checks the copy, then changes the source and
// checks the target didn't change. The last tests assign and pass arrays
// by value thousands of times, which runs out of memory if an assignment
// or a copy leaks. arrassignb tests dynamic arrays, recassign records.

Const
    Loops = 2000;

Type
    TItem = Record
        id : Integer;
        name : String;
    End;
    TStrArr = Array[1..4] Of String;
    TItemArr = Array[1..3] Of TItem;
    TIntArr = Array[-2..2] Of Integer;
    TGrid = Array[1..2] Of TStrArr;
    THolder = Record
        n : Integer;
        strs : TStrArr;
        items : TItemArr;
    End;

Var
    anyErrors : Boolean;
    errList : String;
    i : Integer;
    sa, sb : TStrArr;
    ia, ib : TItemArr;
    na, nb : TIntArr;
    ga, gb : TGrid;
    holder : THolder;

Procedure Error(num : Integer);
Begin
    Writeln('ArrAssign (', num, ')');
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
    If Length(acc) < 150 Then acc := acc + 'arrassign:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Procedure FillStrs(Var a : TStrArr; tag : String);
Begin
    For i := 1 To 4 Do a[i] := WriteStr(tag, i);
End;

Function IsStrs(Var a : TStrArr; tag : String) : Boolean;
Var
    k : Integer;
    ok : Boolean;
Begin
    ok := true;
    For k := 1 To 4 Do
        If CompareStr(a[k], WriteStr(tag, k)) <> 0 Then ok := false;
    IsStrs := ok;
End;

Procedure FillItems(Var a : TItemArr; base : Integer; tag : String);
Begin
    For i := 1 To 3 Do Begin
        a[i].id := base + i;
        a[i].name := WriteStr(tag, i);
    End;
End;

Function IsItems(Var a : TItemArr; base : Integer; tag : String) : Boolean;
Var
    k : Integer;
    ok : Boolean;
Begin
    ok := true;
    For k := 1 To 3 Do Begin
        If a[k].id <> base + k Then ok := false;
        If CompareStr(a[k].name, WriteStr(tag, k)) <> 0 Then ok := false;
    End;
    IsItems := ok;
End;

Procedure TestStatic;
Begin
    // Integers, with bounds that don't start at 1
    For i := -2 To 2 Do nb[i] := i * 7;
    na := nb;
    For i := -2 To 2 Do nb[i] := 0;
    For i := -2 To 2 Do
        If na[i] <> i * 7 Then Error(1);
    // Strings
    FillStrs(sa, 'x');
    FillStrs(sb, 'b');
    sa := sb;
    If Not IsStrs(sa, 'b') Then Error(2);
    FillStrs(sb, 'changed');
    If Not IsStrs(sa, 'b') Then Error(3);
    sb := sa;
    sa[2] := '';
    If Not IsStrs(sb, 'b') Then Error(4);
    // Records with strings
    FillItems(ia, 0, 'i');
    FillItems(ib, 10, 'item');
    ia := ib;
    If Not IsItems(ia, 10, 'item') Then Error(5);
    FillItems(ib, 20, 'changed');
    If Not IsItems(ia, 10, 'item') Then Error(6);
    // Arrays of arrays of strings
    FillStrs(ga[1], 'g1');
    FillStrs(ga[2], 'g2');
    gb := ga;
    FillStrs(ga[1], 'c1');
    ga[2, 3] := 'c2';
    If Not IsStrs(gb[1], 'g1') Then Error(7);
    If Not IsStrs(gb[2], 'g2') Then Error(8);
End;

Procedure TestLocals;
Var
    t : TStrArr;
    u : TItemArr;
Begin
    FillStrs(sb, 'loc');
    t := sb;
    FillStrs(sb, 'changed');
    If Not IsStrs(t, 'loc') Then Error(10);
    sb := t;
    t[1] := 'changed';
    If Not IsStrs(sb, 'loc') Then Error(11);
    FillItems(ib, 30, 'locitem');
    u := ib;
    FillItems(ib, 40, 'changed');
    If Not IsItems(u, 30, 'locitem') Then Error(12);
End;

Procedure AssignVar(Var t : TStrArr; Var s : TStrArr);
Begin
    t := s;
End;

Procedure AssignValue(v : TItemArr);
Begin
    If Not IsItems(v, 50, 'val') Then Error(20);
    v := ib;
    If Not IsItems(v, 60, 'other') Then Error(21);
    v[2].name := 'changed';
End;

Procedure TestParams;
Begin
    FillStrs(sa, 'x');
    FillStrs(sb, 'var');
    AssignVar(sa, sb);
    FillStrs(sb, 'changed');
    If Not IsStrs(sa, 'var') Then Error(22);
    // A field and an element as Var parameters
    AssignVar(holder.strs, sa);
    AssignVar(ga[2], holder.strs);
    holder.strs[1] := 'changed';
    If Not IsStrs(ga[2], 'var') Then Error(23);
    // A value parameter as the target
    FillItems(ia, 50, 'val');
    FillItems(ib, 60, 'other');
    AssignValue(ia);
    If Not IsItems(ia, 50, 'val') Then Error(24);
    If Not IsItems(ib, 60, 'other') Then Error(25);
End;

Procedure TestFieldsAndElements;
Begin
    // An element that is an array, as target and source
    FillStrs(sa, 'el');
    ga[1] := sa;
    FillStrs(sa, 'changed');
    If Not IsStrs(ga[1], 'el') Then Error(30);
    sb := ga[1];
    i := 2;
    ga[i] := ga[1];
    ga[1, 1] := 'changed';
    ga[1, 4] := 'changed';
    If Not IsStrs(sb, 'el') Then Error(31);
    If Not IsStrs(ga[2], 'el') Then Error(32);
    // Fields
    holder.n := 77;
    FillStrs(sa, 'fld');
    holder.strs := sa;
    FillStrs(sa, 'changed');
    If Not IsStrs(holder.strs, 'fld') Then Error(33);
    FillItems(ib, 70, 'hold');
    holder.items := ib;
    FillItems(ib, 80, 'changed');
    If Not IsItems(holder.items, 70, 'hold') Then Error(34);
    ia := holder.items;
    holder.items[3].name := 'changed';
    If Not IsItems(ia, 70, 'hold') Then Error(35);
    ga[2] := holder.strs;
    holder.strs := ga[2];
    If holder.n <> 77 Then Error(36);
    If Not IsStrs(ga[2], 'fld') Then Error(37);
End;

Procedure TestSwap;
Var
    tmp : TStrArr;
Begin
    FillStrs(sa, 'first');
    FillStrs(sb, 'second');
    tmp := sa;
    sa := sb;
    sb := tmp;
    If Not IsStrs(sa, 'second') Then Error(40);
    If Not IsStrs(sb, 'first') Then Error(41);
    tmp[1] := 'changed';
    If Not IsStrs(sb, 'first') Then Error(42);
    // Rows of a grid
    FillStrs(ga[1], 'row1');
    FillStrs(ga[2], 'row2');
    tmp := ga[1];
    ga[1] := ga[2];
    ga[2] := tmp;
    If Not IsStrs(ga[1], 'row2') Then Error(43);
    If Not IsStrs(ga[2], 'row1') Then Error(44);
End;

Procedure TestSelf;
Begin
    FillStrs(sa, 'self');
    sa := sa;
    If Not IsStrs(sa, 'self') Then Error(50);
    FillStrs(ga[1], 'selfel');
    i := 1;
    ga[i] := ga[1];
    If Not IsStrs(ga[1], 'selfel') Then Error(51);
    AssignVar(sa, sa);
    If Not IsStrs(sa, 'self') Then Error(52);
End;

// v is a copy of the argument: changing it leaves the caller's
Procedure Take(v : TStrArr; tag : String; num : Integer);
Begin
    If Not IsStrs(v, tag) Then Error(num);
    v[1] := 'changed';
    v[4] := 'changed';
End;

Procedure TakeItems(v : TItemArr; base : Integer; num : Integer);
Begin
    If Not IsItems(v, base, 'by') Then Error(num);
    v[1].name := 'changed';
End;

// Passes its own parameters on by value
Procedure Relay(v : TStrArr; Var w : TStrArr);
Begin
    Take(v, 'rel', 60);
    If Not IsStrs(v, 'rel') Then Error(61);
    Take(w, 'relv', 62);
    If Not IsStrs(w, 'relv') Then Error(63);
End;

Procedure TestByValue;
Begin
    FillStrs(sa, 'rel');
    FillStrs(sb, 'relv');
    Relay(sa, sb);
    If Not IsStrs(sa, 'rel') Then Error(64);
    If Not IsStrs(sb, 'relv') Then Error(65);
    // From an element and a field
    FillStrs(ga[2], 'byel');
    i := 2;
    Take(ga[i], 'byel', 66);
    If Not IsStrs(ga[2], 'byel') Then Error(67);
    FillStrs(holder.strs, 'byfld');
    Take(holder.strs, 'byfld', 68);
    If Not IsStrs(holder.strs, 'byfld') Then Error(69);
    FillItems(holder.items, 70, 'by');
    TakeItems(holder.items, 70, 70);
    If Not IsItems(holder.items, 70, 'by') Then Error(71);
End;

// Thousands of assignments and copies: each frees the target's strings
// and makes new ones, so a leak runs the heap out
Procedure TestLeaks;
Var
    t : TStrArr;
Begin
    FillStrs(sb, 'leak');
    FillItems(ib, 80, 'by');
    For i := 1 To Loops Do Begin
        sa := sb;
        t := sa;
        ga[(i Mod 2) + 1] := t;
        holder.strs := ga[(i Mod 2) + 1];
        ia := ib;
    End;
    If Not IsStrs(sa, 'leak') Then Error(80);
    If Not IsStrs(holder.strs, 'leak') Then Error(81);
    If Not IsItems(ia, 80, 'by') Then Error(82);
    For i := 1 To Loops Do Take(ga[1], 'leak', 83);
    For i := 1 To Loops Do TakeItems(ia, 80, 84);
End;

Begin
    Writeln('Running array assignment tests');

    anyErrors := false;
    errList := '';

    TestStatic;
    TestLocals;
    TestParams;
    TestFieldsAndElements;
    TestSwap;
    TestSelf;
    TestByValue;
    TestLeaks;

    If anyErrors Then ReportFailure;
End.
