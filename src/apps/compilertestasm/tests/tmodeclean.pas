Program TModeClean;

// Run after tmodetest2, which ends in a size, scaled, scrolled and on
// page 1: the TextMode library's cleanup must have put back the layout
// and the editor's window as the program found them, which tmodetest2
// recorded at Snap, and given up the draw page and the $12000 block. It
// doesn't use the library, whose init would read the layout again.

Const
    VicCtrl3 = $D031;
    TextXPos = $D04C;
    TextYPos = $D04E;
    LineStepReg = $D058;
    ChrXScl = $D05A;
    ChrYScl = $D05B;
    ChrCount = $D05E;
    ScrnPtr = $D060;
    ColPtr = $D064;
    DispRows = $D07B;
    LsOwner = $1D03;
    LsFlags = $1D50;
    Snap = $1C00;

Var
    errList : String;

Procedure Error(num : Integer);
Begin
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
    If Length(acc) < 150 Then acc := acc + 'tmodeclean:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    errList := '';

    // Checked before anything is printed
    If (Peek(Snap) <> $54) Or (Peek(Snap + 1) <> $4D) Then Error(1)
    Else Begin
        If (Peek(VicCtrl3) & $88) <> Peek(Snap + 2) Then Error(2);
        If PeekW(LineStepReg) <> PeekW(Snap + 3) Then Error(3);
        If Peek(ChrXScl) <> Peek(Snap + 5) Then Error(4);
        If Peek(ChrYScl) <> Peek(Snap + 6) Then Error(5);
        If Peek(ChrCount) <> Peek(Snap + 7) Then Error(6);
        If (PeekL(ScrnPtr) & $FFFFFFF) <> PeekL(Snap + 8) Then Error(7);
        If PeekW(ColPtr) <> PeekW(Snap + 12) Then Error(8);
        If Peek(DispRows) <> Peek(Snap + 14) Then Error(9);
        If (PeekW(TextXPos) & $FFF) <> PeekW(Snap + 15) Then Error(10);
        If (PeekW(TextYPos) & $FFF) <> PeekW(Snap + 17) Then Error(11);
        If Peek($E4) <> Peek(Snap + 19) Then Error(12);
        If Peek($E5) <> Peek(Snap + 20) Then Error(13);
        If Peek($E6) <> Peek(Snap + 21) Then Error(14);
        If Peek($E7) <> Peek(Snap + 22) Then Error(15);
    End;
    If Peek(LsFlags) <> 0 Then Error(16);
    If Peek(LsOwner) <> 0 Then Error(17);
    Poke(Snap, 0);

    Writeln('Running textmode cleanup test');
    If Length(errList) > 0 Then Begin
        Writeln('TModeClean failed:', errList);
        ReportFailure;
    End;
End.
