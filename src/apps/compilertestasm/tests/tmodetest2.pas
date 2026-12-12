Program TModeTest2;

// Tests the TextMode library's pages: page 1 at $12000 (colour RAM at
// $FF82000), cleared when the library takes the $12000 block and once
// for each size, and the draw page, which Screen and ScreenBlocks follow
// through the shared library area ($1D00, libshared.inc).
//
// It records the layout as the program started at Snap, then ends with a
// size, a scale, a fine scroll and page 1 shown and drawn on:
// tmodeclean, run next, checks that cleanup put the layout back.
//
// The letters drawn are lower case in the source, which petcat makes
// PETSCII $41-$5A, screen codes 1-26.

Uses Screen, ScreenBlocks, TextMode;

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
    ColorRam = $FF80000;
    EdColor = $F1;
    LsOwner = $1D03;
    LsFlags = $1D50;
    LsPage = $1D51;
    LsScr = $1D52;
    LsCol = $1D56;
    Page0 = $40800;
    Page1 = $12000;
    Page1Col = $FF82000;
    Kernal = $0800;
    Snap = $1C00;

Var
    anyErrors : Boolean;
    errList : String;
    k0 : Byte;

// Records an error. Nothing is printed until the end.
Procedure Error(num : Integer);
Begin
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
    If Length(acc) < 150 Then acc := acc + 'tmodetest2:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

// Fills count bytes from addr with val
Procedure Fill(addr : Cardinal; count : Word; val : Byte);
Var
    n : Word;
Begin
    For n := 0 To count - 1 Do Poke(addr + n, val);
End;

// The count bytes from addr must all be val
Procedure ExpectFill(addr : Cardinal; count : Word; val : Byte;
    num : Integer);
Var
    n : Word;
    bad : Boolean;
Begin
    bad := false;
    For n := 0 To count - 1 Do
        If Peek(addr + n) <> val Then bad := true;
    If bad Then Error(num);
End;

// The page shown
Procedure ExpectShown(scr : Cardinal; col : Word; num : Integer);
Begin
    If (PeekL(ScrnPtr) & $FFFFFFF) <> scr Then Error(num);
    If PeekW(ColPtr) <> col Then Error(num + 1);
End;

// The draw page in the shared library area
Procedure ExpectDraw(page : Byte; scr : Cardinal; col : Word; num : Integer);
Begin
    If Peek(LsFlags) <> 1 Then Error(num);
    If Peek(LsPage) <> page Then Error(num + 1);
    If PeekL(LsScr) <> scr Then Error(num + 2);
    If PeekW(LsCol) <> col Then Error(num + 3);
End;

// Records the layout as the program started, for tmodeclean
Procedure Snapshot;
Begin
    Poke(Snap, $54);
    Poke(Snap + 1, $4D);
    Poke(Snap + 2, Peek(VicCtrl3) & $88);
    PokeW(Snap + 3, PeekW(LineStepReg));
    Poke(Snap + 5, Peek(ChrXScl));
    Poke(Snap + 6, Peek(ChrYScl));
    Poke(Snap + 7, Peek(ChrCount));
    PokeL(Snap + 8, PeekL(ScrnPtr) & $FFFFFFF);
    PokeW(Snap + 12, PeekW(ColPtr));
    Poke(Snap + 14, Peek(DispRows));
    PokeW(Snap + 15, PeekW(TextXPos) & $FFF);
    PokeW(Snap + 17, PeekW(TextYPos) & $FFF);
    Poke(Snap + 19, Peek($E4));
    Poke(Snap + 20, Peek($E5));
    Poke(Snap + 21, Peek($E6));
    Poke(Snap + 22, Peek($E7));
End;

// Pages on the KERNAL's screen, before any size: page 0 is $0800
Procedure KernalPages;
Begin
    If Peek(LsOwner) <> 0 Then Error(10);
    If Peek(LsFlags) <> 0 Then Error(11);
    Fill(Page1, 2001, $AA);
    Fill(Page1Col, 2000, $AA);
    k0 := Peek(Kernal);

    // Drawn on, not shown: the library takes the block and clears 80x25
    SetDrawPage(1);
    ExpectDraw(1, Page1, $2000, 12);
    If Peek(LsOwner) <> 2 Then Error(16);
    ExpectFill(Page1, 2000, $20, 17);
    ExpectFill(Page1Col, 2000, Peek(EdColor), 18);
    If Peek(Page1 + 2000) <> $AA Then Error(19);
    ExpectShown(Kernal, 0, 20);
    SetTextColor(6);
    DrawCharRaw(1, 1, Chr(9));
    If Peek(Page1) <> 9 Then Error(22);
    If Peek(Page1Col) <> 6 Then Error(23);
    If Peek(Kernal) <> k0 Then Error(24);
    If GetCharRaw(1, 1) <> 9 Then Error(25);
    // ScreenBlocks draws on it too
    FillRect(2, 1, 2, 1, 'x');
    If (Peek(Page1 + 1) <> 24) Or (Peek(Page1 + 2) <> 24) Then Error(26);
    If Peek(Kernal + 1) = 24 Then Error(27);

    // Shown: not cleared again
    ShowPage(1);
    ExpectShown(Page1, $2000, 28);
    If Peek(Page1) <> 9 Then Error(30);

    // Drawing on page 0 while page 1 is shown
    SetDrawPage(0);
    ExpectDraw(0, Kernal, 0, 31);
    DrawCharRaw(80, 25, Chr(10));
    If Peek(Kernal + 1999) <> 10 Then Error(35);
    If Peek(Page1 + 1999) <> $20 Then Error(36);
    ShowPage(0);
    ExpectShown(Kernal, 0, 37);

    // Another library took the block: page 1 is cleared again
    Poke(LsOwner, 1);
    Poke(Page1, 99);
    SetDrawPage(1);
    If Peek(Page1) <> $20 Then Error(39);
    If Peek(LsOwner) <> 2 Then Error(40);

    // Any other page does nothing
    SetDrawPage(2);
    ExpectDraw(1, Page1, $2000, 41);
    ShowPage(3);
    ExpectShown(Kernal, 0, 45);
End;

// Pages in a size: page 0 is SetTextSize's, and page 1 is cleared again
Procedure SizePages;
Begin
    Poke(Page1 + 799, $66);
    Poke(Page1 + 800, $55);
    SetTextSize(40, 20);
    If Peek(LsFlags) <> 0 Then Error(50);
    ExpectShown(Page0, $4000, 51);

    // Shown, and drawn on with no draw page set: 40x20 is cleared
    ShowPage(1);
    ExpectShown(Page1, $2000, 53);
    If Peek(Page1 + 799) <> $20 Then Error(55);
    If Peek(Page1 + 800) <> $55 Then Error(56);
    SetTextColor(7);
    DrawCharRaw(40, 20, Chr(12));
    If Peek(Page1 + 799) <> 12 Then Error(57);
    If Peek(Page1Col + 799) <> 7 Then Error(58);
    If Peek(Page0 + 799) <> $20 Then Error(59);

    // Page 0 drawn on and read while page 1 is shown, and the other way
    SetDrawPage(0);
    ExpectDraw(0, Page0, $4000, 60);
    DrawCharRaw(40, 20, Chr(13));
    If Peek(Page0 + 799) <> 13 Then Error(64);
    If GetCharRaw(40, 20) <> 13 Then Error(65);
    ShowPage(0);
    SetDrawPage(1);
    If GetCharRaw(40, 20) <> 12 Then Error(66);
    FillRect(1, 1, 1, 1, 'y');
    If Peek(Page1) <> 25 Then Error(67);
    If Peek(Page0) <> $20 Then Error(68);
End;

Begin
    Snapshot;
    Writeln('Running textmode tests 2');

    anyErrors := false;
    errList := '';

    KernalPages;
    SizePages;
    ShowPage(0);
    SetDrawPage(0);

    If anyErrors Then Begin
        ReportFailure;
        Writeln('TModeTest2 failed:', errList);
    End;

    // Ends in a size, scaled, scrolled and on page 1: tmodeclean checks
    // cleanup put the layout back. Nothing may print while page 1 is
    // shown: the editor would write at $2000, in the program.
    SetTextSize(100, 30);
    SetCharScale(2, 2);
    SetFineScroll(3, 3);
    SetDrawPage(1);
    ShowPage(1);
End.
