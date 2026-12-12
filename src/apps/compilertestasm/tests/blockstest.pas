Program BlocksTest;

// Tests the ScreenBlocks library's FillRect, ColorRect and DrawBox by
// reading back what they write (blockstest2 has the rest: one program ran
// the compiler out of memory). Screen and colour RAM are found as the
// library finds them, from the VIC-IV's registers (see screentest). Rows
// and columns are 1-based, and nothing outside the window may be written:
// row 0, column 0, past the right edge and past the last row. Screen is
// linked too, for its modes and window, and its copy of the layout must
// agree with ScreenBlocks'.
//
// The letters are lower case in the source, which petcat makes PETSCII
// $41-$5A, screen codes 1-26.

Uses Screen, ScreenBlocks;

Const
    ScrnPtr = $D060;
    ColPtr = $D064;
    LineStepReg = $D058;
    ColorRam = $FF80000;
    // The PETSCII box characters' screen codes
    BoxTL = $70;
    BoxTR = $6E;
    BoxBL = $6D;
    BoxBR = $7D;
    BoxH = $40;
    BoxV = $5D;

Var
    anyErrors : Boolean;
    errList : String;
    scrBase, colBase : Cardinal;
    lineStep : Word;
    i : Byte;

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
    If Length(acc) < 150 Then acc := acc + 'blockstest:' + errList + '; ';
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


// Fills the whole screen with one cell
Procedure Fill(ch, color : Byte; cols, rows : Byte);
Var
    c, r : Byte;
Begin
    For r := 1 To rows Do
        For c := 1 To cols Do SetCell(c, r, ch, color);
End;

Procedure FillTests;
Begin
    Mode(80, 25);
    Fill(32, 5, 80, 25);

    // Characters only, PETSCII converted
    FillRect(2, 2, 3, 2, 'a');
    Expect(2, 2, 1, 5, 1);
    Expect(4, 3, 1, 5, 3);
    Expect(1, 2, 32, 5, 5);
    Expect(5, 2, 32, 5, 7);
    Expect(2, 1, 32, 5, 9);
    Expect(2, 4, 32, 5, 11);

    // Clipped at the right and bottom edges, and no wrap
    FillRect(79, 24, 5, 5, 'b');
    Expect(79, 24, 2, 5, 13);
    Expect(80, 25, 2, 5, 15);
    Expect(1, 25, 32, 5, 17);
    Expect(78, 24, 32, 5, 19);

    // Column 0 and row 0 are off the screen
    FillRect(0, 7, 3, 1, 'c');
    Expect(1, 7, 3, 5, 21);
    Expect(2, 7, 3, 5, 23);
    Expect(3, 7, 32, 5, 25);
    Expect(80, 6, 32, 5, 27);
    FillRect(5, 0, 1, 2, 'd');
    Expect(5, 1, 4, 5, 29);
    Expect(5, 2, 32, 5, 31);

    // Nothing for an empty or off-screen rectangle
    FillRect(10, 10, 0, 5, 'e');
    FillRect(10, 10, 5, 0, 'e');
    FillRect(81, 10, 5, 5, 'e');
    FillRect(10, 26, 5, 5, 'e');
    FillRect(0, 10, 1, 5, 'e');
    FillRect(255, 255, 255, 255, 'e');
    For i := 1 To 80 Do If ScrAt(i, 10) <> 32 Then Error(33);

    // In a window
    Window(10, 12, 20, 15);
    FillRect(1, 1, 80, 25, 'f');
    FullWindow;
    Expect(10, 12, 6, 5, 34);
    Expect(20, 15, 6, 5, 36);
    Expect(9, 12, 32, 5, 38);
    Expect(21, 12, 32, 5, 40);
    Expect(10, 11, 32, 5, 42);
    Expect(10, 16, 32, 5, 44);

    // 40x25: nothing reaches the 40 bytes after the screen
    Mode(40, 25);
    Fill(32, 5, 40, 25);
    For i := 1 To 40 Do SetCell(i, 26, 22, 5);
    FillRect(38, 24, 10, 10, 'g');
    Expect(40, 25, 7, 5, 46);
    Expect(38, 24, 7, 5, 48);
    For i := 1 To 40 Do Expect(i, 26, 22, 5, 50);

    // 80x50, in bank 4
    Mode(80, 50);
    Fill(32, 5, 80, 50);
    FillRect(79, 49, 5, 5, 'h');
    Expect(80, 50, 8, 5, 52);
    Expect(79, 49, 8, 5, 54);
    Expect(78, 50, 32, 5, 56);
    // Screen's and ScreenBlocks' layouts agree
    DrawText(40, 30, 'ab');
    FillRect(41, 30, 1, 1, 'z');
    If (GetCharRaw(40, 30) <> 1) Or (GetCharRaw(41, 30) <> 26) Then
        Error(58);
    If ScrAt(41, 30) <> 26 Then Error(59);
End;

// ColorRect gives the colour, 16-31 bold, and keeps blink, reverse and
// underline. DrawBox draws in the same way.
Procedure ColorTests;
Begin
    Mode(80, 25);
    Fill(1, 5, 80, 25);
    SetCell(2, 2, 2, $A3);
    SetCell(3, 2, 3, $5F);
    ColorRect(2, 2, 2, 1, 7);
    Expect(2, 2, 2, $A7, 60);
    Expect(3, 2, 3, $17, 62);
    Expect(1, 2, 1, 5, 64);
    Expect(4, 2, 1, 5, 66);
    ColorRect(2, 2, 2, 1, 18);
    Expect(2, 2, 2, $E2, 68);
    Expect(3, 2, 3, $52, 70);
    If GetColor(3, 2) <> 18 Then Error(72);
    ColorRect(2, 2, 1, 1, 37);
    Expect(2, 2, 2, $A5, 73);

    // Clipped
    ColorRect(78, 24, 10, 10, 2);
    Expect(80, 25, 1, 2, 75);
    Expect(78, 24, 1, 2, 77);
    Expect(77, 24, 1, 5, 79);
    Expect(1, 25, 1, 5, 81);
    ColorRect(0, 0, 2, 2, 3);
    Expect(1, 1, 1, 3, 83);
    Expect(2, 1, 1, 5, 85);
    Window(5, 5, 6, 6);
    ColorRect(1, 1, 80, 25, 4);
    FullWindow;
    Expect(5, 5, 1, 4, 87);
    Expect(6, 6, 1, 4, 89);
    Expect(4, 5, 1, 5, 91);
    Expect(7, 6, 1, 5, 93);
    Expect(5, 7, 1, 5, 95);
End;

Procedure BoxTests;
Begin
    Mode(80, 25);
    Fill(1, $25, 80, 25);
    DrawBox(5, 5, 4, 3, 7);
    Expect(5, 5, BoxTL, $27, 100);
    Expect(6, 5, BoxH, $27, 102);
    Expect(7, 5, BoxH, $27, 104);
    Expect(8, 5, BoxTR, $27, 106);
    Expect(5, 6, BoxV, $27, 108);
    Expect(8, 6, BoxV, $27, 110);
    Expect(5, 7, BoxBL, $27, 112);
    Expect(6, 7, BoxH, $27, 114);
    Expect(8, 7, BoxBR, $27, 116);
    Expect(6, 6, 1, $25, 118);
    Expect(7, 6, 1, $25, 120);
    Expect(4, 5, 1, $25, 122);
    Expect(9, 7, 1, $25, 124);
    Expect(5, 8, 1, $25, 126);

    // 2x2 is corners alone; narrower or shorter draws nothing
    DrawBox(20, 5, 2, 2, 18);
    Expect(20, 5, BoxTL, $62, 128);
    Expect(21, 5, BoxTR, $62, 130);
    Expect(20, 6, BoxBL, $62, 132);
    Expect(21, 6, BoxBR, $62, 134);
    DrawBox(30, 5, 1, 5, 2);
    DrawBox(30, 5, 5, 1, 2);
    DrawBox(30, 5, 0, 0, 2);
    Expect(30, 5, 1, $25, 136);
    Expect(30, 6, 1, $25, 138);
    Expect(31, 5, 1, $25, 140);

    // Clipped at the right and bottom: no wrap
    DrawBox(78, 24, 5, 4, 3);
    Expect(78, 24, BoxTL, $23, 142);
    Expect(80, 24, BoxH, $23, 144);
    Expect(78, 25, BoxV, $23, 146);
    Expect(79, 25, 1, $25, 148);
    Expect(1, 25, 1, $25, 150);
    Expect(1, 24, 1, $25, 152);

    // Column 0 is off the screen: the left edge is lost
    DrawBox(0, 10, 3, 3, 4);
    Expect(1, 10, BoxH, $24, 154);
    Expect(2, 10, BoxTR, $24, 156);
    Expect(1, 11, 1, $25, 158);
    Expect(2, 11, BoxV, $24, 160);
    Expect(1, 12, BoxH, $24, 162);
    Expect(2, 12, BoxBR, $24, 164);
    Expect(80, 9, 1, $25, 166);

    // Past column 255 is off the screen, not round to column 1
    DrawBox(200, 15, 100, 3, 6);
    DrawBox(255, 15, 3, 3, 6);
    For i := 1 To 80 Do
        If (ScrAt(i, 15) <> 1) Or (ScrAt(i, 17) <> 1) Then Error(168);

    // In a window: only the pieces inside it
    Window(41, 3, 50, 8);
    DrawBox(40, 2, 6, 4, 8);
    FullWindow;
    Expect(40, 2, 1, $25, 169);
    Expect(41, 3, 1, $25, 171);
    Expect(45, 3, BoxV, $28, 173);
    Expect(42, 5, BoxH, $28, 175);
    Expect(45, 5, BoxBR, $28, 177);
    Expect(41, 2, 1, $25, 179);
    Expect(42, 4, 1, $25, 181);
    Expect(41, 5, BoxH, $28, 183);
End;
Begin
    Writeln('Running screen blocks tests');

    anyErrors := false;
    errList := '';

    Mode(80, 25);
    If (scrBase <> $800) Or (colBase <> ColorRam) Then Error(1000)
    Else Begin
        FillTests;
        ColorTests;
        BoxTests;
    End;

    Mode(80, 25);
    SetTextColor(1);
    ClearScreen;
    If anyErrors Then Begin
        Writeln('BlocksTest failed:', errList);
        ReportFailure;
    End;
End.
