Program LibTest;

Uses DemoLib;

Type
    Holder = Record
        n : Integer;
        arr : DemoArray;
        r : DemoRecord;
    End;

Var
	anyErrors : Boolean;
    errList : String;
    ar : DemoArray;
    i : Integer;
    str : String;
    rec : DemoRecord;
    sh : ShortInt;
    h : Holder;
    ars : Array[1..3] Of DemoArray;
    recs : Array[1..3] Of DemoRecord;

Procedure Error(num : Integer);
Begin
    Writeln('LibTest (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

Procedure MyCallbackProc(num : Integer);
Begin
    If i <> 32121 Then Error(35);
    i := num;
End;

Function MyCallbackFunc : Integer;
Begin
    MyCallbackFunc := 12121;
End;

// A Var parameter passed on to a library's Var parameter
Procedure PassOn(Var r : DemoRecord; Var a : DemoArray);
Begin
    DoubleRecord(r);
    DoubleArray(a);
End;

// A library's record or array Var parameter of a field, an element, the
// library's own variable and a Var parameter
Procedure VarTests;
Begin
    h.n := 7;
    For i := 1 To 10 Do h.arr[i] := i;
    h.r.a := 3;
    h.r.b := -4;
    DoubleArray(h.arr);
    If (h.arr[1] <> 2) Or (h.arr[10] <> 20) Or (h.n <> 7) Then Error(37);
    DoubleRecord(h.r);
    If (h.r.a <> 6) Or (h.r.b <> -8) Or (h.n <> 7) Then Error(38);

    For i := 1 To 10 Do ar[i] := i * 3;
    ars[1] := ar;
    ars[2] := ar;
    ars[3] := ar;
    DoubleArray(ars[2]);
    If (ars[2][1] <> 6) Or (ars[2][10] <> 60) Then Error(39);
    If (ars[1][1] <> 3) Or (ars[3][10] <> 30) Then Error(40);

    For i := 1 To 3 Do Begin
        recs[i].a := i;
        recs[i].b := -i;
    End;
    DoubleRecord(recs[2]);
    If (recs[2].a <> 4) Or (recs[2].b <> -4) Then Error(41);
    If (recs[1].a <> 1) Or (recs[3].b <> -3) Then Error(42);

    PublicRecord.a := 11;
    PublicRecord.b := 12;
    DoubleRecord(PublicRecord);
    For i := 1 To 10 Do PublicArray[i] := i;
    DoubleArray(PublicArray);
    If (PublicRecord.a <> 22) Or (PublicRecord.b <> 24) Or
        (PublicArray[1] <> 2) Or (PublicArray[10] <> 20) Then Error(43);

    rec.a := 5;
    rec.b := 6;
    For i := 1 To 10 Do ar[i] := i;
    PassOn(rec, ar);
    PassOn(h.r, ars[3]);
    If (rec.a <> 10) Or (rec.b <> 12) Or (ar[1] <> 2) Or
        (ar[10] <> 20) Then Error(44);
    If (h.r.a <> 12) Or (h.r.b <> -16) Or (ars[3][1] <> 6) Or
        (ars[3][10] <> 60) Then Error(45);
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
    If Length(acc) < 150 Then acc := acc + 'libtest:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
	Writeln('Running library tests');
	
    anyErrors := false;
    errList := '';

    If DemoArea(5, 6) <> 30 Then Error(1);

    // A ShortInt passed to an Integer parameter is sign-extended
    sh := -5;
    If DemoArea(sh, 6) <> -30 Then Error(36);

    i := 1234;
    DoubleParam(i);
    If i <> 2468 Then Error(2);

    ar[1] := 5;
    ar[2] := 22;
    ar[3] := 1;
    ar[4] := 702;
    ar[5] := -5;
    ar[6] := -23456;
    ar[7] := 12345;
    ar[8] := -1;
    ar[9] := 0;
    ar[10] := 501;
    If Biggest(ar) <> 12345 Then Error(3);

    str := 'Hello, World';
    If LastChar(str) <> 'd' Then Error(4);

    rec.a := 1234;
    rec.b := 2345;
    If SumOfRecord(rec) <> 3579 Then Error(5);

    AppendToString(str, ' Abc123');
    If CompareStr(str, 'Hello, World Abc123') <> 0 Then
        Error(6);

    ar[1] := 12;
    ar[2] := 500;
    ar[3] := 1234;
    ar[4] := 10;
    ar[5] := 10000;
    ar[6] := 1;
    ar[7] := 0;
    ar[8] := 99;
    ar[9] := 321;
    ar[10] := -1000;
    doubleArray(ar);
    If ar[1] <> 24 Then Error(7);
    If ar[2] <> 1000 Then Error(8);
    If ar[3] <> 2468 Then Error(9);
    If ar[4] <> 20 Then Error(10);
    If ar[5] <> 20000 Then Error(11);
    If ar[6] <> 2 Then Error(12);
    If ar[7] <> 0 Then Error(13);
    If ar[8] <> 198 Then Error(14);
    If ar[9] <> 642 Then Error(15);
    If ar[10] <> -2000 Then Error(16);

    rec.a := 500;
    rec.b := -10000;
    doubleRecord(rec);
    If rec.a <> 1000 Then Error(17);
    If rec.b <> -20000 Then Error(18);

    PublicInt := 1234;
    doublePublicInt;
    If PublicInt <> 2468 Then Error(19);

    PublicArray[1] := 12;
    PublicArray[2] := 500;
    PublicArray[3] := 1234;
    PublicArray[4] := 10;
    PublicArray[5] := 10000;
    PublicArray[6] := 1;
    PublicArray[7] := 0;
    PublicArray[8] := 99;
    PublicArray[9] := 321;
    PublicArray[10] := -1000;
    DoublePublicArray;
    If PublicArray[1] <> 24 Then Error(20);
    If PublicArray[2] <> 1000 Then Error(21);
    If PublicArray[3] <> 2468 Then Error(22);
    If PublicArray[4] <> 20 Then Error(23);
    If PublicArray[5] <> 20000 Then Error(24);
    If PublicArray[6] <> 2 Then Error(25);
    If PublicArray[7] <> 0 Then Error(26);
    If PublicArray[8] <> 198 Then Error(27);
    If PublicArray[9] <> 642 Then Error(28);
    If PublicArray[10] <> -2000 Then Error(29);

    PublicRecord.a := 99;
    PublicRecord.b := -2400;
    DoublePublicRecord;
    If PublicRecord.a <> 198 Then Error(30);
    If PublicRecord.b <> -4800 Then Error(31);

    PublicString := 'Hello, World';
    AppendToPublicString(' Abc123');
    If CompareStr(PublicString, 'Hello, World Abc123') <> 0 Then
        Error(32);
    
    i := 32121;
    RegisterDemoProc(@MyCallbackProc);
    TestDemoProc(12345);
    If i <> 12345 Then Error(33);

    RegisterDemoFunc(@MyCallbackFunc);
    If TestDemoFunc <> 12121 Then Error(34);

    VarTests;

    If anyErrors Then ReportFailure;
End.
