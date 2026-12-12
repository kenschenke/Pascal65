Program FontsClean;

// Run after fontstest, which ends with a ROM font selected: the Fonts
// library's cleanup must have put back the KERNAL's font (CHARPTR $001000,
// or $001800 in lower case), as the program found it. It doesn't use the
// library, whose init would read the pointer again.

Const
    CharPtr = $D068;

Var
    ptr : Cardinal;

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
    If Length(acc) < 150 Then acc := acc + 'fontsclean: 1; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    Writeln('Running fonts cleanup test');

    ptr := PeekL(CharPtr) & $FFF7FF;
    If ptr <> $1000 Then Begin
        Writeln('FontsClean failed: ', ptr);
        ReportFailure;
    End;
End.
