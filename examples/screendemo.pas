Program ScreenDemo;

Uses Screen, ScreenBlocks, Fonts, TextMode;

Const
    UpperLeft = $e9;
    UpperRight = $df;
    LowerRight = $69;
    LowerLeft = $5f;
    Block = $a0;
    Space = $20;
    Ball = $71;
    BallCode = $51;    // The ball's screen code

Var
    color : Byte;
    i, col, blocks : Byte;
    ch : Char;
    smiley : CharBitmap = ($3C, $42, $A5, $81, $A5, $99, $42, $3C);

Procedure DrawP(col, row : Byte);
Var
    y : Byte;
Begin
    DrawTextRaw(col, row,
        Chr(UpperLeft) + StringOfChar(Chr(Block), 4) + Chr(UpperRight));
    For y := row+1 To row+3 Do
        DrawTextRaw(col, y, Chr(Block) + '    ' + Chr(Block));
    DrawTextRaw(col, row+4, StringOfChar(Chr(Block), 5) + Chr(LowerRight));
    For y := row+5 To row+8 Do DrawCharRaw(col, y, Chr(Block));
End;

Procedure DrawA(col, row : Byte);
Var
    y : Byte;
Begin
    DrawTextRaw(col, row+4, Chr(UpperLeft) + Chr(Block) + Chr(Block) +
        Chr(UpperRight));
    For y := row+5 To row+7 Do
        DrawTextRaw(col, y,
            Chr(Block) + Chr(Space) + Chr(Space) + Chr(Block));
    DrawTextRaw(col, row+8, Chr(LowerLeft) + StringOfChar(Chr(Block), 4));
End;

Procedure DrawS(col, row : Byte);
Begin
    DrawTextRaw(col, row+4, Chr(UpperLeft) + Chr(Block) +
        Chr(Block) + Chr(UpperRight));
    DrawCharRaw(col, row+5, Chr(Block));
    DrawTextRaw(col, row+6, StringOfChar(Chr(Block), 3) + Chr(UpperRight));
    DrawCharRaw(col+3, row+7, Chr(Block));
    DrawTextRaw(col, row+8, Chr(LowerLeft) + Chr(Block) +
        Chr(Block) + Chr(LowerRight));
End;

Procedure DrawC(col, row : Byte);
Var
    y : Byte;
Begin
    DrawTextRaw(col, row+4, Chr(UpperLeft) + Chr(Block) +
        Chr(Block) + Chr(UpperRight));
    For y := row+5 To row+7 Do DrawCharRaw(col, y, Chr(Block));
    DrawTextRaw(col, row+8, Chr(LowerLeft) + Chr(Block) +
        Chr(Block) + Chr(LowerRight));
End;

Procedure DrawL(col, row : Byte);
Var
    y : Byte;
Begin
    For y := row To row + 7 Do DrawCharRaw(col, y, Chr(Block));
    DrawTextRaw(col, row+8, Chr(LowerLeft) + Chr(Block));
End;

Procedure Draw6(col, row : Byte);
Var
    y : Byte;
Begin
    DrawTextRaw(col, row, Chr(UpperLeft) + StringOfChar(Chr(Block), 4) +
        Chr(UpperRight));
    For y := row+1 To row+7 Do DrawCharRaw(col, y, Chr(Block));
    DrawTextRaw(col+1, row+4, StringOfChar(Chr(Block), 4) + Chr(UpperRight));
    For y := row+5 To row+7 Do DrawCharRaw(col+5, y, Chr(Block));
    DrawTextRaw(col, row+8, Chr(LowerLeft) + StringOfChar(Chr(Block), 4) +
        Chr(LowerRight));
End;

Procedure Draw5(col, row : Byte);
Var
    y : Byte;
Begin
    DrawTextRaw(col, row, StringOfChar(Chr(Block), 6));
    For y := row+1 To row+3 Do DrawCharRaw(col, y, Chr(Block));
    DrawTextRaw(col, row+4, StringOfChar(Chr(Block), 5) + Chr(UpperRight));
    For y := row+5 To row+7 Do DrawCharRaw(col+5, y, Chr(Block));
    DrawTextRaw(col, row+8, StringOfChar(Chr(Block), 5) + Chr(LowerRight));
End;

Procedure DrawGrid(col, row : Byte);
Var
    c, r, x, y : Byte;
    chunk, strand : String;
Begin
    y := row;
    chunk := StringOfChar(Chr(Block), 2);
    strand := chunk + ' ' + chunk + ' ' + chunk;
    For r := 1 To 3 Do Begin
        DrawTextRaw(col, y, strand);
        DrawTextRaw(col, y+1, strand);

        y := y + 3;
    End;
End;

// SetAttributes: the VIC-III's blink, reverse, bold and underline
Procedure ShowAttributes;
Begin
    SetTextColor(7);
    DrawText(45, 2, 'attributes:');
    SetAttributes(AttrBlink);
    DrawText(57, 2, 'blink');
    SetAttributes(AttrReverse);
    DrawText(63, 2, 'reverse');
    SetAttributes(AttrBold);
    DrawText(71, 2, 'bold');
    SetAttributes(AttrUnderline);
    DrawText(57, 3, 'underline');
    SetAttributes(0);
    SetTextColor(23);   // Yellow (7) in bold
    DrawText(67, 3, 'color 23');
End;

// Write in a window: it scrolls only the window
Procedure ShowWindow;
Begin
    SetTextColor(13);
    DrawText(45, 5, 'a window:');
    Window(45, 6, 78, 12);
    SetTextColor(11);
    ClearScreen;
    For i := 1 To 12 Do Begin
        Writeln('line ', i, ' scrolls the window');
        For col := 1 To 8 Do WaitVBlank;
    End;
    GotoXY(45, 6);
    InsLine;
    SetTextColor(1);
    Write('inserted at the top');
    GotoXY(45, 9);
    DelLine;
    FullWindow;
End;

// GetCharRaw reads the screen back
Procedure CountBlocks;
Var
    r : Byte;
Begin
    blocks := 0;
    For r := 7 To 25 Do
        For col := 1 To 40 Do
            If GetCharRaw(col, r) = Block Then blocks := blocks + 1;
    SetTextColor(13);
    DrawText(45, 14, WriteStr('blocks in the logo: ', blocks));
End;

// Fonts: each ROM font in turn, then a copy of C in RAM whose ball is a
// smiley. The library puts the KERNAL's font back when the program ends.
Procedure ShowFonts;
Var
    f, n : Byte;
Begin
    SetTextColor(15);
    DrawText(45, 16, 'rom fonts a, b and c');
    For f := RomFontA To RomFontC Do Begin
        SelectRomFont(f);
        For n := 1 To 60 Do WaitVBlank;
    End;
    CopyRomCharset(FontArea);   // C, the font selected last
    SetCharset(FontArea);
    DefineChar(BallCode, smiley);
    DrawText(45, 16, 'a ball of its own   ');
End;

// WaitVBlank paces a ball, once a frame
Procedure Bounce;
Var
    pass : Byte;
Begin
    SetTextColor(10);
    For pass := 1 To 3 Do Begin
        For col := 45 To 78 Do Begin
            WaitVBlank;
            DrawText(col, 17, ' ' + Chr(Ball) + ' ');
        End;
        For col := 78 DownTo 45 Do Begin
            WaitVBlank;
            DrawText(col, 17, ' ' + Chr(Ball) + ' ');
        End;
    End;
End;

// ScreenBlocks: a box, colour, a popup saved and restored, and scrolling
Procedure ShowBlocks;
Var
    saved : Word;
    n : Byte;
Begin
    DrawBox(3, 6, 39, 20, 14);  // Around the logo
    For n := 1 To 6 Do Begin    // The grid changes colour
        ColorRect(25, 17, 8, 8, n + 1);
        For col := 1 To 10 Do WaitVBlank;
    End;

    saved := SaveRect(48, 7, 28, 7);
    FillRect(48, 7, 28, 7, ' ');
    ColorRect(48, 7, 28, 7, 1);
    DrawBox(48, 7, 28, 7, 7);
    SetTextColor(1);
    DrawText(50, 9, 'a popup over the text');
    DrawText(50, 11, 'press a key to close it');
    ch := GetKey;
    RestoreRect(saved);

    // The logo slides right inside the box, and back
    For n := 1 To 3 Do Begin
        ScrollRect(4, 7, 37, 18, ScrollRight);
        For col := 1 To 5 Do WaitVBlank;
    End;
    For n := 1 To 3 Do Begin
        ScrollRect(4, 7, 37, 18, ScrollLeft);
        For col := 1 To 5 Do WaitVBlank;
    End;
End;

// TextMode: the screen sways a pixel at a time, the text grows wider,
// and a second page is drawn unseen, then shown
Procedure ShowTextMode;
Var
    n, x : Byte;
Begin
    For n := 1 To 3 Do Begin
        For x := 0 To 7 Do Begin
            WaitVBlank;
            WaitVBlank;
            SetFineScroll(x, x);
        End;
        For x := 7 DownTo 0 Do Begin
            WaitVBlank;
            WaitVBlank;
            SetFineScroll(x, x);
        End;
    End;
    SetCharScale(2, 1);
    For n := 1 To 90 Do WaitVBlank;
    SetCharScale(1, 1);

    // Nothing may be printed while page 1 is shown
    SetDrawPage(1);
    FillRect(1, 1, 80, 25, ' ');
    DrawBox(20, 8, 40, 9, 7);
    SetTextColor(1);
    DrawText(30, 12, 'page 1, drawn unseen');
    ShowPage(1);
    For n := 1 To 120 Do WaitVBlank;
    ShowPage(0);
    SetDrawPage(0);
End;

// A size of its own: 100 columns and 30 rows. Write can't follow it, but
// the drawing routines do. The library puts the KERNAL's screen back when
// the program ends.
Procedure ShowSize;
Begin
    SetTextSize(100, 30);
    DrawBox(1, 1, 100, 30, 14);
    SetTextColor(1);
    DrawText(33, 14, 'one hundred columns and thirty rows');
    DrawText(42, 16, 'press a key to end');
    ch := GetKey;
End;

Begin
    SetBackgroundColor(0);  // Black
    SetBorderColor(0);      // Black
    SetUpperCase();
    ClearScreen();
    SetTextColor(1);

    color := 2;
    SetTextColor(color);
    color := color + 1;
    SetTextColor(color);

    DrawP(5, 7);
    color := color + 1;
    SetTextColor(color);
    DrawA(12, 7);
    color := color + 1;
    SetTextColor(color);
    DrawS(18, 7);
    color := color + 1;
    SetTextColor(color);
    DrawC(23, 7);
    color := color + 1;
    SetTextColor(color);
    DrawA(28, 7);
    color := color + 1;
    SetTextColor(color);
    DrawL(34, 7);
    color := color + 1;
    SetTextColor(color);

    Draw6(8, 17);
    color := color + 1;
    SetTextColor(color);
    Draw5(15, 17);
    color := color + 1;
    SetTextColor(color);

    DrawGrid(25, 17);

    ShowAttributes;
    ShowWindow;
    CountBlocks;
    ShowFonts;
    Bounce;
    ShowBlocks;
    ShowTextMode;

    SetTextColor(1);
    GotoXY(45, 20);
    Write('press a key ');
    CursorOn;
    ch := GetKey;
    CursorOff;
    ClearScreen;
    ShowSize;
End.
