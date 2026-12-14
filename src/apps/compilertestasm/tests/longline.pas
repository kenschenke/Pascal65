Program LongLine;

// Lines of 120 characters, the longest a line can be (plans/editor120.md,
// phase 2). Each string literal below is a line of its own: 118 characters
// and its quotes, and 117 with a semicolon.

Const
    TheLongConstant =
'012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456';

Var
    anyErrors : Boolean;
    errList : String;
    s : String;

Procedure Error(num : Integer);
Begin
    Writeln('LongLine (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

// This line is 120 characters long, the longest the compiler takes (MAX_LINE_LENGTH in linelen.inc). It ends here......
Function LengthOfTheLongLiterals(t : String) : Integer;
Begin
    LengthOfTheLongLiterals := Length(t);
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
    If Length(acc) < 150 Then acc := acc + 'longline:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    anyErrors := false;
    errList := '';

    Writeln('Running long line tests');

    s :=
'0123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567'
    ;
    If Length(s) <> 118 Then Error(1);
    If s[1] <> '0' Then Error(2);
    If s[118] <> '7' Then Error(3);
    If LengthOfTheLongLiterals(s) <> 118 Then Error(4);

    s := TheLongConstant;
    If Length(s) <> 117 Then Error(5);
    If s[117] <> '6' Then Error(6);
    If LengthOfTheLongLiterals(TheLongConstant) <> 117 Then Error(7);

    If anyErrors Then ReportFailure;
End.
