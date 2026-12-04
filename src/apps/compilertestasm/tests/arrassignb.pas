Program ArrAssignB;

// Tests whole-array assignment of dynamic arrays (plans/structassign.md).
// The target gets a new block, as long as the source's, that shares
// nothing with it, so each case checks the copy, then changes the source
// and checks the target didn't change. The last tests assign thousands
// of times, which runs out of memory if an assignment leaks. arrassign
// tests static arrays.

Const
    Loops = 2000;

Type
    TItem = Record
        id : Integer;
        name : String;
    End;
    TDynInt = Array Of Integer;
    TDynStr = Array Of String;
    TDynItem = Array Of TItem;

Var
    anyErrors : Boolean;
    errList : String;
    i : Integer;
    da, db, dempty : TDynInt;
    dsa, dsb : TDynStr;
    dia, dib : TDynItem;

Procedure Error(num : Integer);
Begin
    Writeln('ArrAssignB (', num, ')');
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
    If Length(acc) < 150 Then acc := acc + 'arrassignb:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Procedure TestInts;
Begin
    // A longer source
    SetLength(db, 6);
    For i := 0 To 5 Do db[i] := i * 3;
    SetLength(da, 2);
    da := db;
    If Length(da) <> 6 Then Error(1);
    For i := 0 To 5 Do db[i] := -1;
    For i := 0 To 5 Do
        If da[i] <> i * 3 Then Error(2);
    // A shorter source
    SetLength(db, 2);
    db[0] := 100;
    db[1] := 101;
    da := db;
    If Length(da) <> 2 Then Error(3);
    If (da[0] <> 100) Or (da[1] <> 101) Then Error(4);
    db[0] := 0;
    If da[0] <> 100 Then Error(5);
    // The source's length changes, not the target's
    SetLength(db, 10);
    If Length(da) <> 2 Then Error(6);
    SetLength(da, 4);
    If Length(db) <> 10 Then Error(7);
    // An empty source, then an empty target
    da := dempty;
    If Length(da) <> 0 Then Error(8);
    da := db;
    If Length(da) <> 10 Then Error(9);
    If da[0] <> 0 Then Error(10);
    SetLength(db, 0);
    da := db;
    If (Length(da) <> 0) Or (High(da) <> -1) Then Error(11);
    SetLength(da, 1);
    If Length(db) <> 0 Then Error(12);
End;

Procedure TestStrs;
Begin
    SetLength(dsb, 5);
    For i := 0 To 4 Do dsb[i] := WriteStr('ds', i);
    SetLength(dsa, 1);
    dsa[0] := 'old';
    dsa := dsb;
    If Length(dsa) <> 5 Then Error(20);
    For i := 0 To 4 Do dsb[i] := 'changed';
    For i := 0 To 4 Do
        If CompareStr(dsa[i], WriteStr('ds', i)) <> 0 Then Error(21);
    SetLength(dsb, 2);
    dsa := dsb;
    If Length(dsa) <> 2 Then Error(22);
    If CompareStr(dsa[1], 'changed') <> 0 Then Error(23);
    dsb[1] := 'new';
    If CompareStr(dsa[1], 'changed') <> 0 Then Error(24);
End;

Procedure TestItems;
Begin
    SetLength(dib, 3);
    For i := 0 To 2 Do Begin
        dib[i].id := i + 200;
        dib[i].name := WriteStr('di', i);
    End;
    dia := dib;
    If Length(dia) <> 3 Then Error(30);
    For i := 0 To 2 Do Begin
        dib[i].id := 0;
        dib[i].name := 'changed';
    End;
    For i := 0 To 2 Do Begin
        If dia[i].id <> i + 200 Then Error(31);
        If CompareStr(dia[i].name, WriteStr('di', i)) <> 0 Then Error(32);
    End;
    SetLength(dib, 0);
    dia := dib;
    If Length(dia) <> 0 Then Error(33);
End;

Procedure AssignVar(Var t : TDynStr; Var s : TDynStr);
Begin
    t := s;
End;

Procedure AssignValue(v : TDynStr);
Begin
    v := dsb;
    If Length(v) <> 3 Then Error(40);
    v[0] := 'changed';
End;

Procedure TestParams;
Begin
    SetLength(dsb, 3);
    For i := 0 To 2 Do dsb[i] := WriteStr('dp', i);
    SetLength(dsa, 1);
    AssignVar(dsa, dsb);
    dsb[2] := 'changed';
    If Length(dsa) <> 3 Then Error(41);
    If CompareStr(dsa[2], 'dp2') <> 0 Then Error(42);
    SetLength(dsa, 1);
    AssignValue(dsa);
    If Length(dsa) <> 1 Then Error(43);
    If CompareStr(dsb[0], 'dp0') <> 0 Then Error(44);
End;

Procedure TestSwap;
Var
    tmp : TDynInt;
Begin
    SetLength(da, 2);
    da[0] := 1;
    da[1] := 2;
    SetLength(db, 3);
    db[0] := 7;
    db[1] := 8;
    db[2] := 9;
    tmp := da;
    da := db;
    db := tmp;
    If (Length(da) <> 3) Or (da[2] <> 9) Then Error(50);
    If (Length(db) <> 2) Or (db[1] <> 2) Then Error(51);
    tmp[0] := 0;
    If db[0] <> 1 Then Error(52);
End;

Procedure TestSelf;
Begin
    SetLength(dsa, 2);
    dsa[0] := 'd0';
    dsa[1] := 'd1';
    dsa := dsa;
    AssignVar(dsa, dsa);
    If Length(dsa) <> 2 Then Error(60);
    If CompareStr(dsa[1], 'd1') <> 0 Then Error(61);
End;

// A pointer's target that is a dynamic array: p^ is the slot the
// pointer points to, so assigning to it replaces that array's block
Procedure TestPointers;
Var
    pd : ^TDynStr;
    dc : TDynStr;
Begin
    SetLength(dsa, 1);
    dsa[0] := 'pa';
    SetLength(dsb, 3);
    For i := 0 To 2 Do dsb[i] := WriteStr('pb', i);
    pd := @dsa;
    // Read through the pointer
    dc := pd^;
    If Length(dc) <> 1 Then Error(80);
    dsa[0] := 'changed';
    If CompareStr(dc[0], 'pa') <> 0 Then Error(81);
    // Written through the pointer
    pd^ := dsb;
    If Length(dsa) <> 3 Then Error(82);
    If Length(pd^) <> 3 Then Error(83);
    dsb[1] := 'changed';
    If CompareStr(dsa[1], 'pb1') <> 0 Then Error(84);
    If CompareStr(pd^[1], 'pb1') <> 0 Then Error(85);
    // Passed by Var through the pointer
    AssignVar(pd^, dc);
    If Length(dsa) <> 1 Then Error(86);
    If CompareStr(dsa[0], 'pa') <> 0 Then Error(87);
    // To itself
    pd^ := dsa;
    If CompareStr(dsa[0], 'pa') <> 0 Then Error(88);
    For i := 1 To Loops Do pd^ := dsb;
    If CompareStr(dsa[2], 'pb2') <> 0 Then Error(89);
End;

// Thousands of assignments: each frees the target's block and strings
// and makes new ones, so a leak runs the heap out
Procedure TestLeaks;
Begin
    SetLength(dsb, 4);
    For i := 0 To 3 Do dsb[i] := WriteStr('dleak', i);
    For i := 1 To Loops Do dsa := dsb;
    If CompareStr(dsa[3], 'dleak3') <> 0 Then Error(70);
    // A source whose length changes each time
    For i := 1 To Loops Do Begin
        SetLength(dsb, (i Mod 5) + 1);
        dsb[0] := 'grow';
        dsa := dsb;
    End;
    If Length(dsa) <> 1 Then Error(71);
    If CompareStr(dsa[0], 'grow') <> 0 Then Error(72);
    // Records with strings
    SetLength(dib, 3);
    For i := 0 To 2 Do dib[i].name := WriteStr('ri', i);
    For i := 1 To Loops Do dia := dib;
    If CompareStr(dia[2].name, 'ri2') <> 0 Then Error(73);
End;

Begin
    Writeln('Running array assignment tests B');

    anyErrors := false;
    errList := '';

    TestInts;
    TestStrs;
    TestItems;
    TestParams;
    TestSwap;
    TestSelf;
    TestPointers;
    TestLeaks;

    If anyErrors Then ReportFailure;
End.
