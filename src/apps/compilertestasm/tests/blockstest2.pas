Program BlocksTest2;

// Tests the ScreenBlocks library's ScrollRect, SaveRect and RestoreRect,
// and its routines with the cursor drawn, by reading back what they write
// (blockstest has the rest: one program ran the compiler out of memory).
// Screen and colour RAM are found as the library finds them, from the
// VIC-IV's registers (see screentest). Rows and columns are 1-based, and
// nothing outside the window may be written: row 0, column 0, past the
// right edge and past the last row. A saved rectangle is read anywhere on
// the screen and restored in the window.
//
// The letters are lower case in the source, which petcat makes PETSCII
// $41-$5A, screen codes 1-26.

Uses Screen, ScreenBlocks;

Const
    ScrnPtr = $D060;
    ColPtr = $D064;
    LineStepReg = $D058;
    ColorRam = $FF80000;
    // The editor's cursor: bit 7 of CursState is set while it is drawn,
    // and CursOff is 0 while it flashes
    CursState = $111F;
    CursOff = $1120;

Var
    anyErrors : Boolean;
    errList : String;
    scrBase, colBase : Cardinal;
    lineStep : Word;
    i : Byte;
    h : Word;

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
    If Length(acc) < 150 Then acc := acc + 'blockstest2:' + errList + '; ';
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

Procedure Mode(cols, rows : Byte);
Begin
    SetScreenSize(cols, rows);
    ReadLayout;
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

// A pattern of screen codes (letters) and whole colour bytes, attributes
// too, different in each cell near another
Function PatCh(col, row : Byte) : Byte;
Begin
    PatCh := Byte((row * 7 + col) Mod 26 + 1);
End;

Function PatCol(col, row : Byte) : Byte;
Begin
    PatCol := Byte(row * 37 + col * 11);
End;

Procedure Pattern(col, row, width, height : Byte);
Var
    c, r, lastC, lastR : Byte;
Begin
    lastC := Byte(col + width - 1);
    lastR := Byte(row + height - 1);
    For r := row To lastR Do
        For c := col To lastC Do SetCell(c, r, PatCh(c, r), PatCol(c, r));
End;

// Checks the cell holds the pattern of the cell at srcCol, srcRow
Procedure ExpectPat(col, row, srcCol, srcRow : Byte; num : Integer);
Begin
    Expect(col, row, PatCh(srcCol, srcRow), PatCol(srcCol, srcRow), num);
End;

// Checks the cell is a space in its own pattern colour, as a scroll
// leaves the cells it clears
Procedure ExpectCleared(col, row : Byte; num : Integer);
Begin
    Expect(col, row, 32, PatCol(col, row), num);
End;

// Fills the whole screen with one cell
Procedure Fill(ch, color : Byte; cols, rows : Byte);
Var
    c, r : Byte;
Begin
    For r := 1 To rows Do
        For c := 1 To cols Do SetCell(c, r, ch, color);
End;

Procedure ScrollTests;
Var
    c, r : Byte;
Begin
    Mode(80, 25);

    // Up: each row takes the one below, and the last is cleared, keeping
    // its colours
    Fill(1, 5, 80, 25);
    Pattern(2, 2, 3, 3);
    ScrollRect(2, 2, 3, 3, ScrollUp);
    For c := 2 To 4 Do Begin
        ExpectPat(c, 2, c, 3, 200);
        ExpectPat(c, 3, c, 4, 202);
        ExpectCleared(c, 4, 204);
    End;
    Expect(1, 2, 1, 5, 206);
    Expect(5, 2, 1, 5, 208);
    Expect(2, 1, 1, 5, 210);
    Expect(2, 5, 1, 5, 212);

    // Down
    Pattern(2, 2, 3, 3);
    ScrollRect(2, 2, 3, 3, ScrollDown);
    For c := 2 To 4 Do Begin
        ExpectCleared(c, 2, 214);
        ExpectPat(c, 3, c, 2, 216);
        ExpectPat(c, 4, c, 3, 218);
    End;
    Expect(2, 1, 1, 5, 220);
    Expect(2, 5, 1, 5, 222);

    // Left
    Pattern(2, 2, 3, 3);
    ScrollRect(2, 2, 3, 3, ScrollLeft);
    For r := 2 To 4 Do Begin
        ExpectPat(2, r, 3, r, 224);
        ExpectPat(3, r, 4, r, 226);
        ExpectCleared(4, r, 228);
        Expect(1, r, 1, 5, 230);
        Expect(5, r, 1, 5, 232);
    End;

    // Right
    Pattern(2, 2, 3, 3);
    ScrollRect(2, 2, 3, 3, ScrollRight);
    For r := 2 To 4 Do Begin
        ExpectCleared(2, r, 234);
        ExpectPat(3, r, 2, r, 236);
        ExpectPat(4, r, 3, r, 238);
        Expect(1, r, 1, 5, 240);
        Expect(5, r, 1, 5, 242);
    End;

    // A direction past ScrollRight does nothing
    Pattern(2, 2, 3, 3);
    ScrollRect(2, 2, 3, 3, 4);
    For r := 2 To 4 Do
        For c := 2 To 4 Do ExpectPat(c, r, c, r, 244);

    // One row or column is only cleared
    ScrollRect(2, 2, 3, 1, ScrollUp);
    ScrollRect(2, 4, 1, 1, ScrollRight);
    ExpectCleared(2, 2, 246);
    ExpectCleared(4, 2, 248);
    ExpectPat(2, 3, 2, 3, 250);
    ExpectCleared(2, 4, 252);
    ExpectPat(3, 4, 3, 4, 254);

    // Clipped at the right edge: no wrap. A long row, right and left.
    Fill(1, 5, 80, 25);
    Pattern(60, 10, 21, 2);
    ScrollRect(60, 10, 40, 1, ScrollRight);
    ExpectCleared(60, 10, 256);
    For c := 61 To 80 Do ExpectPat(c, 10, c - 1, 10, 258);
    Expect(1, 11, 1, 5, 260);
    ScrollRect(60, 11, 40, 1, ScrollLeft);
    For c := 60 To 79 Do ExpectPat(c, 11, c + 1, 11, 262);
    ExpectCleared(80, 11, 264);
    Expect(1, 12, 1, 5, 266);

    // Clipped at the bottom, and in a window
    Pattern(1, 24, 3, 2);
    ScrollRect(1, 24, 3, 9, ScrollDown);
    ExpectCleared(1, 24, 268);
    ExpectPat(1, 25, 1, 24, 270);
    Pattern(10, 2, 6, 6);
    Window(11, 3, 13, 5);
    ScrollRect(1, 1, 80, 25, ScrollUp);
    FullWindow;
    ExpectPat(11, 3, 11, 4, 272);
    ExpectPat(13, 4, 13, 5, 274);
    ExpectCleared(12, 5, 276);
    For i := 2 To 7 Do Begin
        ExpectPat(10, i, 10, i, 278);
        ExpectPat(14, i, 14, i, 280);
    End;
    ExpectPat(11, 2, 11, 2, 282);
    ExpectPat(11, 6, 11, 6, 284);

    // 80x50, near the bottom, in bank 4
    Mode(80, 50);
    Pattern(70, 47, 11, 4);
    ScrollRect(70, 47, 20, 10, ScrollUp);
    ExpectPat(70, 47, 70, 48, 286);
    ExpectPat(80, 49, 80, 50, 288);
    ExpectCleared(75, 50, 290);
    ScrollRect(70, 47, 20, 10, ScrollLeft);
    ExpectPat(70, 47, 71, 48, 292);
    // The cleared column keeps the colours the scroll up left there
    Expect(80, 48, 32, PatCol(80, 49), 294);
End;

Procedure SaveTests;
Var
    n : Integer;
Begin
    Mode(80, 25);
    Fill(1, 5, 80, 25);

    // Back as it was, colours whole
    Pattern(10, 10, 5, 3);
    h := SaveRect(10, 10, 5, 3);
    If h = 0 Then Error(300);
    FillRect(1, 1, 80, 25, 'x');
    ColorRect(1, 1, 80, 25, 2);
    RestoreRect(h);
    For i := 10 To 14 Do Begin
        ExpectPat(i, 10, i, 10, 301);
        ExpectPat(i, 12, i, 12, 303);
    End;
    Expect(9, 10, 24, 2, 305);
    Expect(15, 12, 24, 2, 307);
    Expect(10, 13, 24, 2, 309);

    // Clipped to the screen when saved, to the window when restored
    Fill(1, 5, 80, 25);
    Pattern(1, 1, 3, 1);
    Pattern(78, 25, 3, 1);
    h := SaveRect(0, 1, 3, 1);
    FillRect(1, 1, 80, 1, 'x');
    RestoreRect(h);
    ExpectPat(1, 1, 1, 1, 311);
    ExpectPat(2, 1, 2, 1, 313);
    Expect(3, 1, 24, PatCol(3, 1), 315);
    h := SaveRect(78, 25, 10, 10);
    FillRect(1, 25, 80, 1, 'x');
    RestoreRect(h);
    ExpectPat(78, 25, 78, 25, 317);
    ExpectPat(80, 25, 80, 25, 319);
    Expect(77, 25, 24, 5, 321);
    If SaveRect(81, 1, 1, 1) <> 0 Then Error(323);
    If SaveRect(1, 26, 1, 1) <> 0 Then Error(324);
    If SaveRect(5, 5, 0, 1) <> 0 Then Error(325);
    RestoreRect(0);

    Pattern(20, 5, 4, 4);
    Window(21, 6, 22, 20);
    h := SaveRect(20, 5, 4, 4);
    FullWindow;
    FillRect(20, 5, 4, 4, 'x');
    Window(21, 6, 22, 20);
    RestoreRect(h);
    FullWindow;
    ExpectPat(21, 6, 21, 6, 326);
    ExpectPat(22, 8, 22, 8, 328);
    Expect(20, 6, 24, PatCol(20, 6), 330);
    Expect(23, 6, 24, PatCol(23, 6), 332);
    Expect(21, 5, 24, PatCol(21, 5), 334);

    // A leak would run the heap out of memory
    For n := 1 To 200 Do Begin
        h := SaveRect(1, 1, 40, 10);
        RestoreRect(h);
    End;
    // A rectangle as large as the heap allows is out of memory, not
    // smaller (2 bytes a cell is past $FFFF at 255x255): not tested,
    // since it is a runtime error.

    // Restored after 80 columns become 40, clipped to the new screen
    Pattern(35, 2, 10, 2);
    h := SaveRect(35, 2, 10, 2);
    Mode(40, 25);
    Fill(1, 5, 40, 25);
    RestoreRect(h);
    For i := 35 To 40 Do Begin
        ExpectPat(i, 2, i, 2, 336);
        ExpectPat(i, 3, i, 3, 338);
    End;
    Expect(1, 3, 1, 5, 340);
    Expect(1, 4, 1, 5, 342);

    // 80x50
    Mode(80, 50);
    Pattern(1, 48, 80, 3);
    h := SaveRect(1, 48, 80, 3);
    Fill(1, 5, 80, 50);
    RestoreRect(h);
    ExpectPat(1, 48, 1, 48, 344);
    ExpectPat(80, 50, 80, 50, 346);
    ExpectPat(40, 49, 40, 49, 348);
End;

// The editor's cursor, which Screen's CursorOn flashes: a cell written
// while it is drawn must not get the old one back, and a cell saved under
// it is saved as it is, not reversed
Procedure WaitCursorDrawn(num : Integer);
Var
    n : Cardinal;
Begin
    n := 0;
    While (Peek(CursState) & $80 = 0) And (n < 100000) Do n := n + 1;
    If n >= 100000 Then Error(num);
End;

Procedure CursorTests;
Begin
    Mode(80, 25);
    Fill(1, 5, 80, 25);
    GotoXY(5, 5);
    CursorOn;
    WaitCursorDrawn(350);
    If ScrAt(5, 5) <> 129 Then Error(351);
    FillRect(5, 5, 1, 1, 'q');
    If ScrAt(5, 5) <> 17 Then Error(352);
    If Peek(CursOff) <> 0 Then Error(353);
    WaitCursorDrawn(354);
    h := SaveRect(5, 5, 1, 1);
    CursorOff;
    Expect(5, 5, 17, 5, 355);
    FillRect(5, 5, 1, 1, 'z');
    RestoreRect(h);
    Expect(5, 5, 17, 5, 357);
    // Off, it stays off
    If Peek(CursOff) = 0 Then Error(359);
End;

Begin
    Writeln('Running screen blocks tests 2');

    anyErrors := false;
    errList := '';

    Mode(80, 25);
    If (scrBase <> $800) Or (colBase <> ColorRam) Then Error(1000)
    Else Begin
        ScrollTests;
        SaveTests;
        CursorTests;
    End;

    Mode(80, 25);
    SetTextColor(1);
    ClearScreen;
    If anyErrors Then Begin
        Writeln('BlocksTest2 failed:', errList);
        ReportFailure;
    End;
End.
