Program ScreenTest2;

// Tests the Screen library's cursor and window routines, phase 2 of
// plans/screenlib.md (screentest.pas has the rest; one program was too
// big to compile). The cursor and the window are the KERNAL editor's, so
// the checks read its variables (ROM 920413) as well as screen and colour
// RAM, found as in screentest. Rows and columns are 1-based on the whole
// screen.
//
// The letters drawn are lower case in the source, which petcat makes
// PETSCII $41-$5A, screen codes 1-26.

Uses Screen;

Const
    ScrnPtr = $D060;
    ColPtr = $D064;
    LineStepReg = $D058;
    ColorRam = $FF80000;
    // The KERNAL editor's window, absolute, 0-based and inclusive
    WinBottom = $E4;
    WinTop = $E5;
    WinLeft = $E6;
    WinRight = $E7;
    // Its cursor: bit 7 of CursState is set while the cursor is drawn,
    // and CursOff is 0 while it flashes
    CursState = $111F;
    CursOff = $1120;
    ChroutVec = $0326;

Var
    anyErrors : Boolean;
    errList : String;
    scrBase, colBase : Cardinal;
    lineStep : Word;
    i : Byte;
    savedW : Word;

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
    If Length(acc) < 150 Then acc := acc + 'screentest2:' + errList + '; ';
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

// Checks the editor's window: left, top, right and bottom, 1-based
Procedure ExpectWindow(left, top, right, bottom : Byte; num : Integer);
Begin
    If (Peek(WinLeft) <> left - 1) Or (Peek(WinTop) <> top - 1) Or
        (Peek(WinRight) <> right - 1) Or (Peek(WinBottom) <> bottom - 1)
        Then Error(num);
End;

Procedure ExpectCursor(col, row : Byte; num : Integer);
Begin
    If (WhereX <> col) Or (WhereY <> row) Then Error(num);
End;

// Waits for the editor to draw the cursor, at most a few seconds
Procedure WaitCursorDrawn(num : Integer);
Var
    n : Cardinal;
Begin
    n := 0;
    While (Peek(CursState) & $80 = 0) And (n < 100000) Do n := n + 1;
    If n >= 100000 Then Error(num);
End;

// Checks the cursor is off: not flashing, not drawn and CHROUT unhooked
Procedure ExpectCursorOff(vec : Word; num : Integer);
Begin
    If Peek(CursOff) = 0 Then Error(num);
    If Peek(CursState) & $80 <> 0 Then Error(num + 1);
    If PeekW(ChroutVec) <> vec Then Error(num + 2);
End;

Procedure CursorTests;
Begin
    SetTextColor(3);
    ClearScreen;
    // ClearScreen clears in the library's colour, and Write uses it too
    If ColAt(1, 1) <> 3 Then Error(120);
    If ColAt(80, 25) <> 3 Then Error(121);
    ExpectCursor(1, 1, 122);
    GotoXY(10, 5);
    ExpectCursor(10, 5, 123);
    Write('a');
    Expect(10, 5, 1, 3, 124);
    ExpectCursor(11, 5, 126);
    // A cell off the screen doesn't move the cursor
    GotoXY(0, 5);
    GotoXY(81, 5);
    GotoXY(5, 0);
    GotoXY(5, 26);
    ExpectCursor(11, 5, 127);
    GotoXY(80, 25);
    ExpectCursor(80, 25, 128);

    // CursorOn flashes the cursor. Writing over it, with DrawText or
    // Write, or moving it, mustn't leave the old cell behind.
    savedW := PeekW(ChroutVec);
    GotoXY(1, 1);
    DrawText(1, 1, 'q');
    CursorOn;
    If Peek(CursOff) <> 0 Then Error(129);
    If PeekW(ChroutVec) = savedW Then Error(130);
    WaitCursorDrawn(131);
    If ScrAt(1, 1) <> 145 Then Error(132);
    DrawText(1, 1, 'r');
    CursorOff;
    Expect(1, 1, 18, 3, 133);
    ExpectCursorOff(savedW, 135);

    CursorOn;
    WaitCursorDrawn(138);
    Write('s');
    CursorOff;
    Expect(1, 1, 19, 3, 139);
    Expect(2, 1, 32, 3, 141);
    ExpectCursor(2, 1, 143);
    ExpectCursorOff(savedW, 144);

    CursorOn;
    CursorOn;
    GotoXY(5, 5);
    WaitCursorDrawn(147);
    If ScrAt(5, 5) <> 160 Then Error(148);
    GotoXY(1, 2);
    WaitCursorDrawn(149);
    CursorOff;
    Expect(5, 5, 32, 3, 150);
    Expect(1, 2, 32, 3, 152);
    ExpectCursorOff(savedW, 154);
    CursorOff;
    ExpectCursorOff(savedW, 157);
End;

Procedure WindowTests;
Begin
    SetTextColor(3);
    ClearScreen;
    ExpectWindow(1, 1, 80, 25, 160);

    // Markers around the window
    For i := 3 To 10 Do Begin
        SetCell(4, i, 22, 5);
        SetCell(21, i, 23, 5);
    End;
    For i := 5 To 20 Do Begin
        SetCell(i, 2, 24, 5);
        SetCell(i, 11, 25, 5);
    End;

    // Bad windows are ignored
    Window(0, 3, 20, 10);
    Window(5, 0, 20, 10);
    Window(5, 3, 4, 10);
    Window(5, 3, 20, 2);
    Window(5, 3, 81, 10);
    Window(5, 3, 20, 26);
    ExpectWindow(1, 1, 80, 25, 161);

    Window(5, 3, 20, 10);
    ExpectWindow(5, 3, 20, 10, 162);
    ExpectCursor(5, 3, 163);
    // GotoXY is on the whole screen, and only inside the window
    GotoXY(1, 1);
    ExpectCursor(5, 3, 164);
    GotoXY(20, 10);
    ExpectCursor(20, 10, 165);
    GotoXY(21, 10);
    GotoXY(20, 11);
    GotoXY(4, 3);
    GotoXY(5, 2);
    ExpectCursor(20, 10, 166);

    // Drawing is clipped to the window
    SetTextColor(7);
    DrawText(3, 3, 'abcdef');
    Expect(5, 3, 3, 7, 167);
    Expect(8, 3, 6, 7, 169);
    DrawText(18, 4, 'abcdef');
    Expect(18, 4, 1, 7, 171);
    Expect(20, 4, 3, 7, 173);
    DrawText(0, 5, 'abcdefg');
    Expect(5, 5, 6, 7, 175);
    Expect(6, 5, 7, 7, 177);
    DrawText(5, 2, 'x');
    DrawText(5, 11, 'x');
    DrawChar(4, 6, 'x');
    DrawChar(21, 6, 'x');
    DrawText(0, 6, 'abcd');
    DrawText(21, 7, 'x');
    For i := 3 To 10 Do Begin
        Expect(4, i, 22, 5, 179);
        Expect(21, i, 23, 5, 181);
    End;
    For i := 5 To 20 Do Begin
        Expect(i, 2, 24, 5, 183);
        Expect(i, 11, 25, 5, 185);
    End;
    If ScrAt(5, 6) <> 32 Then Error(187);

    // ClearScreen clears the window, in the library's colour, and homes
    // the cursor to its top left
    SetTextColor(6);
    GotoXY(10, 10);
    ClearScreen;
    Expect(5, 3, 32, 6, 188);
    Expect(20, 10, 32, 6, 190);
    ExpectCursor(5, 3, 192);

    // Write wraps inside the window
    GotoXY(19, 4);
    Write('abc');
    Expect(19, 4, 1, 6, 193);
    Expect(20, 4, 2, 6, 195);
    Expect(5, 5, 3, 6, 197);

    // ClrEol clears to the window's right edge
    SetTextColor(2);
    DrawText(5, 6, 'abcdefghijklmnop');
    GotoXY(10, 6);
    ClrEol;
    Expect(9, 6, 5, 2, 199);
    Expect(10, 6, 32, 2, 201);
    Expect(20, 6, 32, 2, 203);

    // InsLine and DelLine move the rows below the cursor in the window
    DrawText(5, 7, 'seven');
    DrawText(5, 8, 'eight');
    DrawText(5, 9, 'nine');
    DrawText(5, 10, 'ten');
    GotoXY(7, 7);
    InsLine;
    Expect(5, 7, 32, 2, 205);
    Expect(5, 8, 19, 2, 207);
    Expect(5, 9, 5, 2, 209);
    Expect(5, 10, 14, 2, 211);
    GotoXY(7, 7);
    DelLine;
    Expect(5, 7, 19, 2, 213);
    Expect(5, 8, 5, 2, 215);
    Expect(5, 9, 14, 2, 217);
    Expect(5, 10, 32, 2, 219);
    For i := 3 To 10 Do Begin
        Expect(4, i, 22, 5, 221);
        Expect(21, i, 23, 5, 223);
    End;
    For i := 5 To 20 Do Begin
        Expect(i, 2, 24, 5, 225);
        Expect(i, 11, 25, 5, 227);
    End;

    // FullWindow ends it and homes the cursor
    FullWindow;
    ExpectWindow(1, 1, 80, 25, 229);
    ExpectCursor(1, 1, 230);

    // A mode change ends a window
    Window(5, 3, 20, 10);
    SetScreenSize(40, 25);
    ReadLayout;
    ExpectWindow(1, 1, 40, 25, 231);

    // 40 columns
    SetTextColor(4);
    ClearScreen;
    SetCell(29, 20, 22, 5);
    SetCell(30, 19, 23, 5);
    Window(30, 20, 40, 25);
    ExpectWindow(30, 20, 40, 25, 232);
    DrawText(38, 25, 'abcd');
    Expect(40, 25, 3, 4, 233);
    DrawText(28, 20, 'abcd');
    Expect(30, 20, 3, 4, 235);
    ClearScreen;
    Expect(30, 20, 32, 4, 237);
    Expect(40, 25, 32, 4, 239);
    Expect(29, 20, 22, 5, 241);
    Expect(30, 19, 23, 5, 243);
    FullWindow;
    ExpectWindow(1, 1, 40, 25, 245);

    // 80x50
    SetScreenSize(80, 50);
    ReadLayout;
    ClearScreen;
    Window(70, 45, 80, 50);
    ExpectWindow(70, 45, 80, 50, 246);
    SetCell(70, 44, 23, 5);
    DrawText(78, 50, 'abcd');
    Expect(80, 50, 3, 4, 247);
    GotoXY(80, 50);
    ExpectCursor(80, 50, 249);
    ClearScreen;
    Expect(80, 50, 32, 4, 250);
    Expect(70, 44, 23, 5, 252);
    FullWindow;
    ExpectWindow(1, 1, 80, 50, 254);

    SetScreenSize(80, 25);
    ReadLayout;
End;

Begin
    Writeln('Running screen tests 2');

    anyErrors := false;
    errList := '';

    // The checks poke screen and colour RAM through scrBase and colBase,
    // so they must be right first
    SetScreenSize(80, 25);
    ReadLayout;
    If (scrBase <> $800) Or (colBase <> ColorRam) Then Error(116)
    Else Begin
        CursorTests;
        WindowTests;
    End;

    SetTextColor(1);
    ClearScreen;
    If anyErrors Then Begin
        Writeln('ScreenTest2 failed:', errList);
        ReportFailure;
    End;
End.
