Program TypeCastTest;

Type
    SmallNum = ShortInt;
    MediumNum = Integer;
    LargeNum = LongInt;

Var
    anyErrors : Boolean;
    errList : String;
	b : Byte;
	s : ShortInt;
	i : Integer;
	w : Word;
	l : LongInt;
	c : Cardinal;
    snum : SmallNum;
    mnum : MediumNum;
    lnum : LargeNum;

Procedure Error(num : Integer);
Begin
    Writeln('TypeCast (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

Procedure TestShortAssign;
Begin
    b := Byte(-5);
    If b <> 251 Then Error(100);
    s := ShortInt(200);
    If s <> -56 Then Error(101);
End;

Procedure TestIntAssign;
Begin
    w := Word(-12345);
    If w <> 53191 Then Error(200);
    i := Integer(40000);
    If i <> -25536 Then Error(201);
End;

Procedure TestLongAssign;
Begin
    l := LongInt($ffff0000);
    If l <> -65536 Then Error(300);
    c := Cardinal(-123456);
    If c <> 4294843840 Then Error(301);
End;

Procedure TestTypeDefAssign;
Begin
   snum := SmallNum(200);
   If snum <> -56 Then Error(400);
   mnum := MediumNum(40000);
   If mnum <> -25536 Then Error(401);
   lnum := LongInt($ffff0000);
   If lnum <> -65536 Then Error(402);
End;

Function Twice(n : Word) : Word;
Begin
    Twice := n * 2;
End;

// A cast as an argument or an operand of a comparison
Procedure TestCastOperands;
Var
    ch : Char;
Begin
    i := 321;               // 256 + 65
    If Twice(Word(i)) <> 642 Then Error(500);
    ch := Chr(Byte(i));
    If Ord(ch) <> 65 Then Error(501);
    If Byte(i) <> 65 Then Error(502);
    If Byte(i) >= 66 Then Error(503);
    b := 65;
    If Byte(i) <> b Then Error(504);
    b := 200;
    If ShortInt(b) <> -56 Then Error(505);
    w := 300;
    If ShortInt(w) <> 44 Then Error(506);
    l := -2;
    If Word(l) <> 65534 Then Error(507);
    If Twice(Byte(l)) <> 508 Then Error(508);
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
    If Length(acc) < 150 Then acc := acc + 'typecast:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
	anyErrors := false;
	errList := '';

	Writeln('Running type cast tests');

	TestShortAssign;
    TestIntAssign;
    TestLongAssign;
    TestTypeDefAssign;
    TestCastOperands;

    If anyErrors Then ReportFailure;
End.
