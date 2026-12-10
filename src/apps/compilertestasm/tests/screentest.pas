Program ScreenTest;

// Tests the Screen library's routines by reading back what they write.
// Screen and colour RAM are found as the library finds them, from the
// VIC-IV's registers: SCRNPTR ($D060), COLPTR ($D064, an offset in colour
// RAM at $FF80000) and LINESTEP ($D058, the bytes per row). Rows and
// columns are 1-based, and nothing off the screen may be written: row 0,
// column 0, past the right edge and past the last row. Phase 4's
// attributes and raster waits are here too (AttrTests, TimingTests).
//
// The letters drawn are lower case in the source, which petcat makes
// PETSCII $41-$5A, screen codes 1-26. Upper case would be $C1-$DA.

Uses Screen;

Const
    ScrnPtr = $D060;
    ColPtr = $D064;
    LineStepReg = $D058;
    ChrCount = $D05E;
    DispRows = $D07B;
    CharPtr = $D068;
    ColorRam = $FF80000;

Var
    anyErrors : Boolean;
    errList : String;
    scrBase, colBase : Cardinal;
    lineStep : Word;
    cols, rows : Byte;
    i : Byte;
    s : String;
    saved, charset : Cardinal;
    savedW : Word;
    savedB, border, bkgd : Byte;
    counting : Boolean;
    ticks : Word;

// Records an error. Nothing is printed until the end: a line printed now
// would change the cells the next checks read.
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
    If Length(acc) < 150 Then acc := acc + 'screentest:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Procedure ReadLayout;
Begin
    scrBase := PeekL(ScrnPtr) & $FFFFFFF;
    colBase := ColorRam + PeekW(ColPtr);
    lineStep := PeekW(LineStepReg);
End;

// A cell's offset from the start of screen or colour RAM
Function CellOfs(col, row : Byte) : Cardinal;
Var
    ofs : Cardinal;
Begin
    ofs := row - 1;
    ofs := ofs * lineStep + col - 1;
    CellOfs := ofs;
End;

Function ScrAt(col, row : Byte) : Byte;
Begin
    ScrAt := Peek(scrBase + CellOfs(col, row));
End;

Function ColAt(col, row : Byte) : Byte;
Begin
    ColAt := Peek(colBase + CellOfs(col, row));
End;

Procedure SetCell(col, row, ch, color : Byte);
Begin
    Poke(scrBase + CellOfs(col, row), ch);
    Poke(colBase + CellOfs(col, row), color);
End;

// Checks a cell's screen code and colour
Procedure Expect(col, row, ch, color : Byte; num : Integer);
Begin
    If ScrAt(col, row) <> ch Then Error(num);
    If ColAt(col, row) <> color Then Error(num + 1);
End;

Procedure RunTests;
Begin
    // 80x25
    SetScreenSize(80, 25);
    ReadLayout;
    GetScreenSize(cols, rows);
    If (cols <> 80) Or (rows <> 25) Then Error(1);
    If lineStep <> 80 Then Error(2);

    // ClearScreen fills the screen with spaces
    SetCell(1, 1, 1, 1);
    SetCell(80, 25, 1, 1);
    ClearScreen;
    If ScrAt(1, 1) <> 32 Then Error(3);
    If ScrAt(80, 25) <> 32 Then Error(4);

    // DrawText and DrawChar convert PETSCII, in the text colour
    SetTextColor(7);
    DrawText(1, 1, 'abc');
    Expect(1, 1, 1, 7, 5);
    Expect(2, 1, 2, 7, 7);
    Expect(3, 1, 3, 7, 9);
    DrawChar(80, 25, 'z');
    Expect(80, 25, 26, 7, 11);
    DrawChar(10, 2, '1');
    Expect(10, 2, 49, 7, 13);

    // The raw routines store screen codes as they are, 0 too
    SetTextColor(4);
    DrawCharRaw(5, 2, Chr(0));
    Expect(5, 2, 0, 4, 15);
    DrawTextRaw(1, 3, Chr(0) + Chr(1) + Chr(160));
    Expect(1, 3, 0, 4, 17);
    Expect(2, 3, 1, 4, 19);
    Expect(3, 3, 160, 4, 21);

    // SetReverse sets bit 7 of converted characters only
    SetReverse(True);
    DrawChar(1, 4, 'a');
    If ScrAt(1, 4) <> 129 Then Error(23);
    DrawText(2, 4, 'b');
    If ScrAt(2, 4) <> 130 Then Error(24);
    DrawCharRaw(3, 4, Chr(1));
    If ScrAt(3, 4) <> 1 Then Error(25);
    SetReverse(False);
    DrawChar(4, 4, 'a');
    If ScrAt(4, 4) <> 1 Then Error(26);

    // Text stops at the right edge and doesn't wrap
    SetCell(1, 6, 17, 5);
    SetTextColor(3);
    DrawText(79, 5, 'abcd');
    Expect(79, 5, 1, 3, 27);
    Expect(80, 5, 2, 3, 29);
    Expect(1, 6, 17, 5, 31);
    DrawChar(81, 6, 'x');
    DrawText(81, 6, 'xy');
    DrawText(255, 6, 'xy');
    Expect(1, 6, 17, 5, 33);
    If ScrAt(1, 7) <> 32 Then Error(37);

    // Column 0 is left of the screen: the rest starts at column 1
    SetCell(80, 7, 18, 5);
    DrawText(0, 8, 'xyz');
    Expect(1, 8, 25, 3, 38);
    Expect(2, 8, 26, 3, 40);
    If ScrAt(3, 8) <> 32 Then Error(42);
    Expect(80, 7, 18, 5, 43);
    DrawChar(0, 8, 'q');
    DrawText(0, 8, 'q');
    If ScrAt(1, 8) <> 25 Then Error(45);
    Expect(80, 7, 18, 5, 46);

    // Row 0 and rows past the last draw nothing
    SetCell(1, 1, 19, 5);
    DrawText(1, 0, 'x');
    DrawChar(1, 0, 'x');
    DrawText(1, 26, 'x');
    DrawChar(1, 255, 'x');
    Expect(1, 1, 19, 5, 48);

    // An empty string draws nothing
    DrawText(1, 1, '');
    Expect(1, 1, 19, 5, 50);

    // A string longer than the row
    s := '';
    For i := 1 To 200 Do s := s + 'a';
    SetCell(1, 10, 20, 5);
    DrawText(1, 9, s);
    Expect(1, 9, 1, 3, 52);
    Expect(80, 9, 1, 3, 54);
    Expect(1, 10, 20, 5, 56);
    DrawText(2, 10, s);
    Expect(1, 10, 20, 5, 58);
    Expect(80, 10, 1, 3, 60);

    // 40x25
    SetScreenSize(40, 25);
    ReadLayout;
    GetScreenSize(cols, rows);
    If (cols <> 40) Or (rows <> 25) Then Error(62);
    If lineStep <> 40 Then Error(63);
    ClearScreen;
    SetTextColor(2);
    SetCell(1, 2, 21, 5);
    DrawText(39, 1, 'abc');
    Expect(39, 1, 1, 2, 64);
    Expect(40, 1, 2, 2, 66);
    Expect(1, 2, 21, 5, 68);
    DrawChar(40, 25, 'a');
    Expect(40, 25, 1, 2, 70);
    // The 40 bytes after the screen are row 26 to CellOfs: nothing may
    // reach them
    For i := 1 To 40 Do SetCell(i, 26, 22, 5);
    DrawText(40, 25, 'bc');
    DrawText(1, 26, 'x');
    DrawChar(1, 26, 'x');
    Expect(40, 25, 2, 2, 72);
    For i := 1 To 40 Do Expect(i, 26, 22, 5, 74);

    // 80x50: screen RAM is in bank 4
    SetScreenSize(80, 50);
    ReadLayout;
    GetScreenSize(cols, rows);
    If (cols <> 80) Or (rows <> 50) Then Error(76);
    If scrBase <> $40800 Then Error(77);
    ClearScreen;
    SetTextColor(6);
    DrawText(1, 50, 'hi');
    Expect(1, 50, 8, 6, 78);
    Expect(2, 50, 9, 6, 80);
    DrawText(80, 50, 'ab');
    Expect(80, 50, 1, 6, 82);
    DrawChar(40, 26, 'c');
    Expect(40, 26, 3, 6, 84);
    SetCell(1, 1, 23, 5);
    DrawText(1, 51, 'x');
    DrawText(1, 0, 'x');
    Expect(1, 1, 23, 5, 86);

    // The layout comes from the registers, not the mode
    SetScreenSize(80, 25);
    ReadLayout;
    ClearScreen;
    SetTextColor(8);

    // Bytes per row
    savedW := PeekW(LineStepReg);
    PokeW(LineStepReg, 100);
    SetCell(1, 2, 32, 5);
    Poke(scrBase + 100, 32);
    DrawText(1, 2, 'ab');
    If Peek(scrBase + 100) <> 1 Then Error(88);
    If Peek(scrBase + 101) <> 2 Then Error(89);
    If Peek(colBase + 100) <> 8 Then Error(90);
    If ScrAt(1, 2) <> 32 Then Error(91);
    PokeW(LineStepReg, savedW);

    // Characters per row
    savedB := Peek(ChrCount);
    Poke(ChrCount, 20);
    SetCell(21, 1, 24, 5);
    DrawText(19, 1, 'abc');
    GetScreenSize(cols, rows);
    Poke(ChrCount, savedB);
    Expect(19, 1, 1, 8, 92);
    Expect(20, 1, 2, 8, 94);
    Expect(21, 1, 24, 5, 96);
    If cols <> 20 Then Error(98);

    // Rows
    savedB := Peek(DispRows);
    Poke(DispRows, 9);
    SetCell(1, 11, 25, 5);
    DrawText(1, 10, 'a');
    DrawText(1, 11, 'b');
    GetScreenSize(cols, rows);
    Poke(DispRows, savedB);
    Expect(1, 10, 1, 8, 99);
    Expect(1, 11, 25, 5, 101);
    If rows <> 10 Then Error(103);

    // Screen RAM moved to $40800 (80x50's, unused in 80x25). The KERNAL
    // editor takes SCRNPTR's low 16 bits for its own writes, such as the
    // cursor's blink, so a test mustn't point it where those bits are
    // anything but the editor's screen at $800. At $12000 it would take
    // $2000, in the program (plans/screenlib.md, "The editor").
    SetCell(1, 1, 26, 5);
    Poke($40800, 0);
    Poke($40801, 0);
    saved := PeekL(ScrnPtr);
    Poke(ScrnPtr + 2, 4);
    DrawText(1, 1, 'hi');
    PokeL(ScrnPtr, saved);
    If Peek($40800) <> 8 Then Error(104);
    If Peek($40801) <> 9 Then Error(105);
    If ScrAt(1, 1) <> 26 Then Error(106);

    // Colour RAM moved $800 in
    SetCell(1, 1, 26, 5);
    savedW := PeekW(ColPtr);
    Poke(colBase + $800, 0);
    PokeW(ColPtr, $800);
    SetTextColor(9);
    DrawChar(1, 1, 'a');
    PokeW(ColPtr, savedW);
    If Peek(colBase + $800) <> 9 Then Error(107);
    If ColAt(1, 1) <> 5 Then Error(108);
    If ScrAt(1, 1) <> 1 Then Error(109);

    // The case is bit 11 of the charset in use, whatever font it is
    charset := PeekL(CharPtr) & $FFFFFF;
    SetLowerCase;
    If PeekL(CharPtr) & $FFFFFF <> charset ! $800 Then Error(110);
    SetUpperCase;
    If PeekL(CharPtr) & $FFFFFF <> charset & $FFF7FF Then Error(111);
    saved := PeekL(CharPtr);
    PokeW(CharPtr, $E700);
    Poke(CharPtr + 2, 1);
    SetLowerCase;
    If PeekL(CharPtr) & $FFFFFF <> $1EF00 Then Error(112);
    SetUpperCase;
    If PeekL(CharPtr) & $FFFFFF <> $1E700 Then Error(113);
    PokeL(CharPtr, saved);

    // Border and background
    SetBorderColor(5);
    If Peek($D020) & 15 <> 5 Then Error(114);
    SetBackgroundColor(6);
    If Peek($D021) & 15 <> 6 Then Error(115);
    SetBorderColor(border);
    SetBackgroundColor(bkgd);
End;

// Colour RAM's high nibble is the attributes: blink (bit 4), reverse (5),
// bold (6) and underline (7). Colours 16-31 are 0-15 with bold.
Procedure AttrTests;
Begin
    ClearScreen;
    SetTextColor(18);
    DrawChar(1, 1, 'a');
    Expect(1, 1, 1, $42, 300);
    If GetColor(1, 1) <> 18 Then Error(302);
    SetTextColor(37);
    DrawChar(2, 1, 'a');
    Expect(2, 1, 1, 5, 303);

    SetTextColor(5);
    SetAttributes(AttrBlink);
    DrawChar(1, 2, 'a');
    Expect(1, 2, 1, $15, 305);
    SetAttributes(AttrReverse);
    DrawText(2, 2, 'a');
    Expect(2, 2, 1, $25, 307);
    SetAttributes(AttrBold);
    DrawChar(3, 2, 'a');
    Expect(3, 2, 1, $45, 309);
    If GetColor(3, 2) <> 21 Then Error(311);
    SetAttributes(AttrUnderline);
    DrawChar(4, 2, 'a');
    Expect(4, 2, 1, $85, 312);
    SetAttributes(AttrBlink + AttrReverse + AttrBold + AttrUnderline);
    DrawText(5, 2, 'ab');
    Expect(5, 2, 1, $F5, 314);
    Expect(6, 2, 2, $F5, 316);

    // Bold from the colour and the attribute; bits past the four ignored
    SetTextColor(20);
    SetAttributes(AttrBold);
    DrawChar(7, 2, 'a');
    Expect(7, 2, 1, $44, 318);
    SetTextColor(5);
    SetAttributes(16 + AttrBlink);
    DrawChar(8, 2, 'a');
    Expect(8, 2, 1, $15, 320);

    // The raw routines take them too, and clearing doesn't: the cells
    // cleared, and Write, get the colour alone
    SetTextColor(18);
    SetAttributes(AttrUnderline);
    DrawCharRaw(1, 3, Chr(1));
    Expect(1, 3, 1, $C2, 322);
    ClearScreen;
    Expect(1, 3, 32, $42, 324);
    If Peek($F1) <> $42 Then Error(326);
    SetAttributes(0);
    DrawChar(2, 3, 'a');
    Expect(2, 3, 1, $42, 327);
    SetTextColor(1);
End;

// The VIC-II raster line, the high bit read on both sides of the low byte.
// A line can pass between two Peeks, but the high bit changes only
// twice a frame.
Function Raster : Word;
Var
    lo : Byte;
    w : Word;
Begin
    Repeat
        w := Peek($D011) & 128;
        lo := Peek($D012);
    Until Peek($D011) & 128 = w;
    Raster := w * 2 + lo;
End;

// Checks the raster is at the line or a little past it
Procedure ExpectRaster(line : Word; num : Integer);
Var
    r : Word;
Begin
    r := Raster;
    If (r < line) Or (r > line + 20) Then Error(num);
End;

Procedure Tick;
Begin
    If counting Then ticks := ticks + 1;
End;

Procedure TimingTests;
Var
    n : Byte;
Begin
    WaitRaster(100);
    ExpectRaster(100, 330);
    WaitRaster(50);
    ExpectRaster(50, 331);
    WaitRaster(256);
    ExpectRaster(256, 332);
    WaitVBlank;
    ExpectRaster(251, 333);
    // A line past the frame's last is reached at its end
    WaitRaster(1000);
    If Raster > 20 Then Error(334);

    // Each wait is a frame, with a raster callback running (once a frame)
    SetRasterCallback(@Tick);
    WaitVBlank;
    ticks := 0;
    counting := True;
    For n := 1 To 50 Do WaitVBlank;
    counting := False;
    If (ticks < 49) Or (ticks > 51) Then Error(335);
    ticks := 0;
    counting := True;
    For n := 1 To 50 Do WaitRaster(100);
    counting := False;
    If (ticks < 49) Or (ticks > 51) Then Error(336);
    WaitRaster(100);
    ExpectRaster(100, 337);
End;

Begin
    Writeln('Running screen tests');

    anyErrors := false;
    errList := '';
    border := Peek($D020);
    bkgd := Peek($D021);

    // The checks poke screen and colour RAM through scrBase and colBase,
    // so they must be right first
    SetScreenSize(80, 25);
    ReadLayout;
    If (scrBase <> $800) Or (colBase <> ColorRam) Then Error(116)
    Else Begin
        RunTests;
        AttrTests;
        TimingTests;
    End;

    SetTextColor(1);
    ClearScreen;
    If anyErrors Then Begin
        Writeln('ScreenTest failed:', errList);
        ReportFailure;
    End;
End.
