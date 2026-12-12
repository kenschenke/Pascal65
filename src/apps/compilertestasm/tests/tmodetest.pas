Program TModeTest;

// Tests the TextMode library's sizes, scales and fine scroll by reading
// back the VIC-IV's registers and the memory SetTextSize clears, and
// draws on each size with the Screen library, which follows it.
// tmodetest2 tests the pages, and tmodeclean the cleanup.
//
// Nothing is printed until the end: the editor can't follow a custom
// size, and a line printed would move the cells checked.

Uses Screen, TextMode;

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
    CharPtr = $D068;
    DispRows = $D07B;
    ColorRam = $FF80000;
    WinBottom = $E4;
    WinTop = $E5;
    WinLeft = $E6;
    WinRight = $E7;
    EdColor = $F1;
    LsSig = $1D00;
    LsFlags = $1D50;
    Page0 = $40800;
    Page0Col = $FF84000;
    Kernal = $0800;

Var
    anyErrors : Boolean;
    errList : String;
    cols, rows : Byte;
    bx, by : Word;
    yscl : Byte;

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
    If Length(acc) < 150 Then acc := acc + 'tmodetest:' + errList + '; ';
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

// The layout registers must give this size and CHRXSCL
Procedure ExpectSize(c, r, xscl : Byte; num : Integer);
Begin
    If Peek(ChrCount) <> c Then Error(num);
    If PeekW(LineStepReg) <> c Then Error(num + 1);
    If Peek(DispRows) <> r - 1 Then Error(num + 2);
    If Peek(ChrXScl) <> xscl Then Error(num + 3);
End;

// A size: the registers, page 0, the editor's window and what Screen sees
Procedure SizeTest(c, r, xscl : Byte; num : Integer);
Var
    cells : Word;
    col : Byte;
Begin
    cells := c;
    cells := cells * r;
    Fill(Page0, cells + 1, $AA);
    Fill(Page0Col, cells, $AA);
    SetTextSize(c, r);
    ExpectSize(c, r, xscl, num);
    If (Peek(VicCtrl3) & $80) = 0 Then Error(num + 4);
    If r > 25 Then Begin
        If (Peek(VicCtrl3) & $08) = 0 Then Error(num + 5);
    End Else
        If (Peek(VicCtrl3) & $08) <> 0 Then Error(num + 5);
    If (PeekL(ScrnPtr) & $FFFFFFF) <> Page0 Then Error(num + 6);
    If PeekW(ColPtr) <> $4000 Then Error(num + 7);
    // Cleared to spaces in the editor's colour, and nothing past it
    ExpectFill(Page0, cells, $20, num + 8);
    ExpectFill(Page0Col, cells, Peek(EdColor), num + 9);
    If Peek(Page0 + cells) <> $AA Then Error(num + 10);
    // The editor's window is the whole size
    If Peek(WinTop) <> 0 Then Error(num + 11);
    If Peek(WinLeft) <> 0 Then Error(num + 11);
    If Peek(WinBottom) <> r - 1 Then Error(num + 11);
    If Peek(WinRight) <> c - 1 Then Error(num + 11);
    // Screen draws anywhere on it: the last cell and the first
    GetScreenSize(cols, rows);
    If (cols <> c) Or (rows <> r) Then Error(num + 12);
    DrawCharRaw(1, 1, Chr(8));
    If Peek(Page0) <> 8 Then Error(num + 13);
    DrawCharRaw(c, r, Chr(7));
    If Peek(Page0 + cells - 1) <> 7 Then Error(num + 13);
    If Peek(Page0Col + cells - 1) <> 5 Then Error(num + 14);
    If GetCharRaw(c, r) <> 7 Then Error(num + 15);
    // Column c + 1 is past the screen, and nothing is written there
    If r > 1 Then Begin
        col := c + 1;
        DrawCharRaw(col, 1, Chr(9));
        If Peek(Page0 + c) <> $20 Then Error(num + 16);
    End;
End;

// Sizes SetTextSize refuses leave the last size
Procedure RefuseTest(c, r : Byte; num : Integer);
Begin
    SetTextSize(c, r);
    ExpectSize(40, 20, 60, num);
End;

Procedure SizeTests;
Var
    keep : Cardinal;
Begin
    // A size keeps the charset, which the hot write resets
    keep := PeekL(CharPtr);
    Poke(CharPtr, $00);
    Poke(CharPtr + 1, $E7);
    Poke(CharPtr + 2, $01);
    SetTextSize(80, 25);
    If (PeekL(CharPtr) & $FFFFFF) <> $1E700 Then Error(10);
    Poke(CharPtr, Byte(keep & $FF));
    Poke(CharPtr + 1, Byte((keep >> 8) & $FF));
    Poke(CharPtr + 2, Byte((keep >> 16) & $FF));

    SetTextColor(5);
    SizeTest(80, 25, 120, 20);
    SizeTest(100, 30, 150, 40);
    SizeTest(40, 50, 60, 60);
    SizeTest(81, 10, 122, 80);              // Rounded up
    SizeTest(170, 36, 255, 100);            // 6120 characters
    SizeTest(120, 50, 180, 120);            // 6000 characters
    SizeTest(1, 1, 2, 140);
    SizeTest(40, 20, 60, 160);

    RefuseTest(0, 10, 180);
    RefuseTest(10, 0, 184);
    RefuseTest(171, 10, 188);
    RefuseTest(10, 51, 192);
    RefuseTest(123, 50, 196);               // 6150 characters
    RefuseTest(255, 255, 200);
End;

Procedure ScaleTests;
Begin
    SetTextSize(80, 25);
    yscl := Peek(ChrYScl);
    SetCharScale(2, 1);
    If Peek(ChrXScl) <> 60 Then Error(210);
    If Peek(ChrYScl) <> yscl Then Error(211);
    SetCharScale(1, 3);
    If Peek(ChrXScl) <> 120 Then Error(212);
    If Peek(ChrYScl) <> (yscl + 1) * 3 - 1 Then Error(213);
    SetCharScale(3, 2);
    If Peek(ChrXScl) <> 40 Then Error(214);
    If Peek(ChrYScl) <> (yscl + 1) * 2 - 1 Then Error(215);
    // A scale of 0 does nothing
    SetCharScale(0, 1);
    SetCharScale(1, 0);
    If Peek(ChrXScl) <> 40 Then Error(216);
    If Peek(ChrYScl) <> (yscl + 1) * 2 - 1 Then Error(217);
    // As fine as CHRXSCL goes, and at most 255 rasters
    SetCharScale(250, 255);
    If Peek(ChrXScl) <> 1 Then Error(218);
    If Peek(ChrYScl) <> 255 Then Error(219);
    // Relative to the size: 100 columns are CHRXSCL 150
    SetTextSize(100, 20);
    SetCharScale(2, 1);
    If Peek(ChrXScl) <> 75 Then Error(220);
    SetCharScale(1, 1);
    If Peek(ChrXScl) <> 150 Then Error(221);
    If Peek(ChrYScl) <> yscl Then Error(222);
    // A size puts the scale back
    SetCharScale(2, 2);
    SetTextSize(100, 20);
    If Peek(ChrXScl) <> 150 Then Error(223);
    If Peek(ChrYScl) <> yscl Then Error(224);
End;

Procedure ScrollTests;
Var
    sprt : Byte;
Begin
    SetTextSize(80, 25);
    bx := PeekW(TextXPos) & $FFF;
    by := PeekW(TextYPos) & $FFF;
    SetFineScroll(3, 5);
    If (PeekW(TextXPos) & $FFF) <> bx + 3 Then Error(230);
    If (PeekW(TextYPos) & $FFF) <> by + 5 Then Error(231);
    SetFineScroll(255, 255);
    If (PeekW(TextXPos) & $FFF) <> bx + 255 Then Error(232);
    If (PeekW(TextYPos) & $FFF) <> by + 255 Then Error(233);
    // The upper nibbles are SPRTILEN, which are kept
    sprt := Peek(TextXPos + 1);
    Poke(TextXPos + 1, sprt ! $F0);
    sprt := Peek(TextYPos + 1);
    Poke(TextYPos + 1, sprt ! $F0);
    SetFineScroll(0, 0);
    If PeekW(TextXPos) <> bx ! $F000 Then Error(234);
    If PeekW(TextYPos) <> by ! $F000 Then Error(235);
    Poke(TextXPos + 1, Byte(bx >> 8));
    Poke(TextYPos + 1, Byte(by >> 8));
    // A size puts the scroll back
    SetFineScroll(4, 4);
    SetTextSize(80, 25);
    If (PeekW(TextXPos) & $FFF) <> bx Then Error(236);
    If (PeekW(TextYPos) & $FFF) <> by Then Error(237);
End;

Begin
    Writeln('Running textmode tests');

    anyErrors := false;
    errList := '';

    // Init wrote the shared library area's header
    If (Peek(LsSig) <> $4C) Or (Peek(LsSig + 1) <> $53) Then Error(1);
    If Peek(LsSig + 2) <> 1 Then Error(2);
    If Peek(LsFlags) <> 0 Then Error(3);

    // The KERNAL's screen is left alone
    Poke(Kernal + 1999, 77);
    Poke(ColorRam + 1999, 11);
    SizeTests;
    ScaleTests;
    ScrollTests;
    If Peek(Kernal + 1999) <> 77 Then Error(4);
    If Peek(ColorRam + 1999) <> 11 Then Error(5);

    If anyErrors Then Begin
        ReportFailure;
        Writeln('TModeTest failed:', errList);
    End;
End.
