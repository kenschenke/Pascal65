Program ConstantsTest;

Const
    BoolConst = True;
    CharConst = 'k';
    StrConst = 'Hello World';
    ByteConst = 201;
    ShortConst = -123;
    IntConst = -12345;
    WordConst = 45678;
    LongConst = -123456;
    CardinalConst = 12345678;
    RealConst = 123.456;
    PlusConst = +5;
    PlusIntConst = +1234;
    PlusRealConst = +1.5;
    // Operands for arithmetic between two constants
    WordK = 1234;
    IntK = -500;
    BigK = 100000;
    NegBigK = -100000;
    EmptyConst = '';

Var
	anyErrors : Boolean;
    errList : String;
    s : ShortInt;
    str : String;

Procedure Error(num : Integer);
Begin
    Writeln('Constants (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

// A String parameter is a copy of its argument
Function CopyLen(t : String) : Integer;
Begin
    t[1] := 'J';
    CopyLen := Length(t);
End;

// A routine's own constant
Function LocalConst : Integer;
Const
    Local = 77;
Begin
    LocalConst := Local + 1;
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
    If Length(acc) < 150 Then acc := acc + 'constants:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
	anyErrors := false;
	errList := '';

	Writeln('Running constants tests');

    If BoolConst <> True Then Error(1);
    If CharConst <> 'k' Then Error(2);
    If CompareStr(StrConst, 'Hello World') <> 0 Then Error(3);
    If ByteConst <> 201 Then Error(4);
    If ShortConst <> -123 Then Error(5);
    If IntConst <> -12345 Then Error(6);
    If WordConst <> 45678 Then Error(7);
    If LongConst <> -123456 Then Error(8);
    If CardinalConst <> 12345678 Then Error(9);
    If Abs(RealConst-123.456) > 0.01 Then Error(10);
    // A leading + doesn't make a constant negative
    If PlusConst <> 5 Then Error(11);
    If PlusIntConst <> 1234 Then Error(12);
    If Abs(PlusRealConst-1.5) > 0.01 Then Error(13);

    // Two constants, one signed and one unsigned, in either order
    If WordK + IntK <> 734 Then Error(14);
    If IntK + WordK <> 734 Then Error(15);
    If WordK * IntK <> -617000 Then Error(16);
    If IntK * WordK <> -617000 Then Error(17);
    If BigK + IntK <> 99500 Then Error(18);
    If IntK + BigK <> 99500 Then Error(19);
    If WordK + NegBigK <> -98766 Then Error(20);
    If NegBigK + WordK <> -98766 Then Error(21);

    // A String constant in each use
    str := StrConst;
    If str <> 'Hello World' Then Error(22);
    If StrConst + '!' <> 'Hello World!' Then Error(23);
    If '>' + StrConst <> '>Hello World' Then Error(24);
    If CopyLen(StrConst) <> 11 Then Error(25);
    If StrConst <> 'Hello World' Then Error(26);
    If Length(StrConst) <> 11 Then Error(27);
    If (StrConst[1] <> 'H') Or (StrConst[11] <> 'd') Then Error(28);
    If Not (StrConst < 'Hello Worle') Then Error(29);
    If Not ('Hello' < StrConst) Then Error(30);
    If WriteStr(StrConst, '.') <> 'Hello World.' Then Error(31);
    If Length(EmptyConst) <> 0 Then Error(32);
    str := EmptyConst;
    If str <> '' Then Error(33);
    If LocalConst <> 78 Then Error(34);

    If anyErrors Then ReportFailure;
End.
