Program DivIntTest;

Var
	anyErrors : Boolean;
    errList : String;
	b, b2, b3 : Byte;
	s, s2, s3 : ShortInt;
	i, i2, i3 : Integer;
	w, w2, w3 : Word;
	r : Real;
	l, l2, l3 : LongInt;
	d, d2, d3 : Cardinal;

Procedure Error(num : Integer);
Begin
    Writeln('DivInt (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

Procedure TestByteDivide;
Begin
	b2 := 12;
	b3 := 5;
	w := b2 Div b3;
	If w <> 2 Then Error(1);
	If 12 Div 5 <> 2 Then Error(2);
	If b2 Div 5 <> 2 Then Error(3);
	If 12 Div b3 <> 2 Then Error(4);
	If -5 <> 60 Div -12 Then Error(5);
	If -30000 Div 10 <> -3000 Then Error(6);
	l := 60000;
	If -60000 <> l Div -1 Then Error(7);
	If -60000 <> -120000 Div 2 Then Error(8);
    If 0 <> 0 Div 123 Then Error(9);
	b2 := 128;
	If b2 Div 2 <> 64 Then Error(10);
End;

Procedure TestWordDivide;
Begin
	w2 := 12345;
	w3 := 234;
	If w2 Div w3 <> 52 Then Error(11);
	w2 := 32768;
	w3 := 2;
	If w2 Div w3 <> 16384 Then Error(12);
	w2 := 54321;
	w3 := 2345;
	If w2 Div w3 <> 23 Then Error(13);
End;

Procedure TestCardinalDivide;
Begin
	d2 := 123456;
	d3 := 2;
	d := d2 Div d3;
	If d <> 61728 Then Error(10);
	If -176 <> 12345678 Div -70000 Then Error(14);
    If 0 Div 2147483748 <> 0 Then Error(15);
End;

Procedure TestIntegerDivide;
Begin
	i2 := 135;
	i3 := 45;
	l := i2 Div i3;
	If l <> 3 Then Error(16);
    If -617 <> 1234 Div -2 Then Error(17);
    If -617 <> -1234 Div 2 Then Error(18);
    If 617 <> -1234 Div -2 Then Error(19);
    If 0 <> 0 Div 12345 Then Error(20);
End;

// Multiplying operators group to the left (issue 25). Grouped to the
// right, each of these gives a different answer.
Procedure TestLeftToRight;
Begin
	If 7 - 24 Div 8 * 4 + 6 <> 1 Then Error(21);
	i2 := 24;
	i3 := 8;
	If 7 - i2 Div i3 * 4 + 6 <> 1 Then Error(22);
	If 100 Div 10 Div 5 <> 2 Then Error(23);
	If 17 Mod 5 * 3 <> 6 Then Error(24);
	i2 := 5;
	If i2 * 3 Div 4 <> 3 Then Error(25);
	If i2 * 9 Mod 4 * 2 <> 2 Then Error(26);
	b2 := 12;
	b3 := 10;
	If b2 & b3 ! 1 <> 9 Then Error(27);
	r := 12.0 / 3.0 * 2.0;
	If Abs(r - 8.0) > 0.001 Then Error(28);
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
    If Length(acc) < 150 Then acc := acc + 'divint:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
	anyErrors := false;
	errList := '';

	Writeln('Running divint tests');

	TestByteDivide;
	TestCardinalDivide;
	TestIntegerDivide;
	TestWordDivide;
	TestLeftToRight;

    If anyErrors Then ReportFailure;
End.
