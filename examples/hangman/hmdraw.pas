(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Hangman's screen: the gallows, the word, the prompts and the score
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit HmDraw;

Interface

Uses Screen, HmGame;

Const
    // Colors
    ColorTitle = 7;         // yellow
    ColorLabel = 15;        // light grey
    ColorHit = 13;          // light green
    ColorMiss = 10;         // light red
    ColorBlank = 12;        // grey
    ColorPrompt = 7;        // yellow

Procedure ShowPrompt(msg : String; color : Byte);
Procedure ShowMessage(msg : String; color : Byte; letter : Char);
Procedure ShowNote(msg : String);
Procedure ClearMessage;
Procedure DrawPart(n : Integer);
Procedure DrawWord(reveal : Boolean);
Procedure DrawGuessed;
Procedure DrawMisses;
Procedure DrawScore;
Procedure DrawBoard;
Procedure DrawMusic(musicOn : Boolean);
Procedure SetUpScreen;
Procedure RestoreScreen;

Implementation

Const
    // Screen positions (1-based)
    TitleCol = 34;
    TitleRow = 2;
    LabelCol = 26;
    ValueCol = 35;
    WordRow = 5;
    GuessedRow = 7;
    MissesRow = 9;
    ScoreCol = 3;
    PromptRow = 14;
    MessageRow = 16;
    MusicCol = 67;
    MusicRow = 25;
    // Spaces that clear the prompt or message, to the right edge
    LineWidth = 54;

    // The gallows: the pole, the beam over to the rope, and the base
    PoleCol = 6;
    RopeCol = 12;
    BeamRow = 5;
    BaseRow = 12;
    BaseLeft = 2;
    BaseRight = 12;

    // The hanged man, under the rope
    HeadRow = 7;
    ArmsRow = 8;
    LegsRow = 10;

    // Screen codes in the upper case character set
    ScBlank = $64;          // a line at the bottom of the cell
    ScHoriz = $40;
    ScVert = $5d;
    ScTopLeft = $70;
    ScTopRight = $6e;
    ScBase = $62;           // the lower half of the cell
    ScHead = $51;           // a ball
    ScSlash = $4e;
    ScBackslash = $4d;

    ColorGallows = 8;       // orange
    ColorMan = 1;           // white
    ColorScore = 3;         // cyan

    // The screen state the game changes, put back before it ends
    BorderReg = $D020;
    BackgroundReg = $D021;
    CharsetReg = $D068;     // The character set's address, 3 bytes

Var
    // The screen as the game found it
    OldBorder, OldBackground : Byte;
    OldCharset : Array[0..2] Of Byte;
    OldCols, OldRows : Byte;

// Draws an upper case letter. The words are upper case PETSCII, which
// the upper case character set shows as graphics, so the letter is
// drawn by its screen code: 1 for A to 26 for Z.
Procedure DrawLetter(col, row : Byte; letter : Char);
Begin
    DrawCharRaw(col, row, Chr(Ord(letter) - Ord('A') + 1));
End;

// Clears the prompt or message line from LabelCol to the right edge.
Procedure ClearLine(row : Byte);
Begin
    DrawText(LabelCol, row, StringOfChar(' ', LineWidth));
End;

// Clears the message line.
Procedure ClearMessage;
Begin
    ClearLine(MessageRow);
End;

// Shows msg on the prompt line, in color.
Procedure ShowPrompt(msg : String; color : Byte);
Begin
    ClearLine(PromptRow);
    SetTextColor(color);
    DrawText(LabelCol, PromptRow, msg);
End;

// Shows msg and then letter on the message line, in color.
Procedure ShowMessage(msg : String; color : Byte; letter : Char);
Begin
    ClearLine(MessageRow);
    SetTextColor(color);
    DrawText(LabelCol, MessageRow, msg);
    DrawLetter(LabelCol + Length(msg), MessageRow, letter);
End;

// Shows msg on the message line in ColorLabel.
Procedure ShowNote(msg : String);
Begin
    ClearLine(MessageRow);
    SetTextColor(ColorLabel);
    DrawText(LabelCol, MessageRow, msg);
End;

// Draws the gallows with nobody on it.
Procedure DrawGallows;
Var
    col, row : Byte;
Begin
    SetTextColor(ColorGallows);
    DrawCharRaw(PoleCol, BeamRow, Chr(ScTopLeft));
    For col := PoleCol + 1 To RopeCol - 1 Do
        DrawCharRaw(col, BeamRow, Chr(ScHoriz));
    DrawCharRaw(RopeCol, BeamRow, Chr(ScTopRight));
    DrawCharRaw(RopeCol, BeamRow + 1, Chr(ScVert));
    For row := BeamRow + 1 To BaseRow - 1 Do
        DrawCharRaw(PoleCol, row, Chr(ScVert));
    For col := BaseLeft To BaseRight Do
        DrawCharRaw(col, BaseRow, Chr(ScBase));
End;

// Draws part n of the hanged man, 1 to MaxMisses: the head, body,
// left arm, right arm, left leg and right leg.
Procedure DrawPart(n : Integer);
Begin
    SetTextColor(ColorMan);
    If n = 1 Then
        DrawCharRaw(RopeCol, HeadRow, Chr(ScHead))
    Else If n = 2 Then Begin
        DrawCharRaw(RopeCol, ArmsRow, Chr(ScVert));
        DrawCharRaw(RopeCol, ArmsRow + 1, Chr(ScVert));
    End Else If n = 3 Then
        DrawCharRaw(RopeCol - 1, ArmsRow, Chr(ScSlash))
    Else If n = 4 Then
        DrawCharRaw(RopeCol + 1, ArmsRow, Chr(ScBackslash))
    Else If n = 5 Then
        DrawCharRaw(RopeCol - 1, LegsRow, Chr(ScSlash))
    Else If n = 6 Then
        DrawCharRaw(RopeCol + 1, LegsRow, Chr(ScBackslash));
End;

// Draws the word, a line for each letter not yet guessed. With reveal
// True (a lost round), the missing letters are shown in ColorMiss.
Procedure DrawWord(reveal : Boolean);
Var
    i : Integer;
    col : Byte;
Begin
    col := ValueCol;
    For i := 1 To Length(Secret) Do Begin
        If Guessed[Secret[i]] Then Begin
            SetTextColor(ColorHit);
            DrawLetter(col, WordRow, Secret[i]);
        End Else If reveal Then Begin
            SetTextColor(ColorMiss);
            DrawLetter(col, WordRow, Secret[i]);
        End Else Begin
            SetTextColor(ColorBlank);
            DrawCharRaw(col, WordRow, Chr(ScBlank));
        End;
        col := col + 2;
    End;
End;

// Draws the letters guessed so far in alphabetical order, the ones in
// the word in ColorHit and the misses in ColorMiss. A round ends after
// MaxMisses misses, and the word has at most 12 letters, so the list
// always fits on the line.
Procedure DrawGuessed;
Var
    c : Char;
    col : Byte;
Begin
    col := ValueCol;
    For c := 'A' To 'Z' Do
        If Guessed[c] Then Begin
            If InSecret(c) Then
                SetTextColor(ColorHit)
            Else
                SetTextColor(ColorMiss);
            DrawLetter(col, GuessedRow, c);
            col := col + 2;
        End;
End;

Procedure DrawMisses;
Begin
    If Misses > 0 Then
        SetTextColor(ColorMiss)
    Else
        SetTextColor(ColorLabel);
    DrawText(ValueCol, MissesRow,
        WriteStr(Misses) + ' of ' + WriteStr(MaxMisses));
End;

Procedure DrawScore;
Begin
    SetTextColor(ColorScore);
    DrawText(ScoreCol, PromptRow,
        'won: ' + WriteStr(Won) + '   lost: ' + WriteStr(Lost));
End;

// Clears the screen and draws everything for a new round.
Procedure DrawBoard;
Begin
    ClearScreen;
    SetTextColor(ColorTitle);
    DrawText(TitleCol, TitleRow, 'h a n g m a n');
    SetTextColor(ColorLabel);
    DrawText(LabelCol, WordRow, 'word:');
    DrawText(LabelCol, GuessedRow, 'guessed:');
    DrawText(LabelCol, MissesRow, 'misses:');
    DrawGallows;
    DrawWord(False);
    DrawMisses;
    DrawScore;
End;

// Shows what the 1 key does on the bottom line.
Procedure DrawMusic(musicOn : Boolean);
Begin
    SetTextColor(ColorLabel);
    If musicOn Then
        DrawText(MusicCol, MusicRow, '1: music off')
    Else
        DrawText(MusicCol, MusicRow, '1: music on ');
End;

// Keeps the screen size, colors and character set the game changes,
// then sets the game's: 80 by 25, upper case and black.
Procedure SetUpScreen;
Begin
    GetScreenSize(OldCols, OldRows);
    OldBorder := Peek(BorderReg);
    OldBackground := Peek(BackgroundReg);
    OldCharset[0] := Peek(CharsetReg);
    OldCharset[1] := Peek(CharsetReg + 1);
    OldCharset[2] := Peek(CharsetReg + 2);

    SetScreenSize(80, 25);
    SetUpperCase;
    SetBackgroundColor(0);
    SetBorderColor(0);
End;

// Puts back what SetUpScreen kept and clears the screen for BASIC. The
// size goes first, since changing it can reset the rest.
Procedure RestoreScreen;
Begin
    SetScreenSize(OldCols, OldRows);
    Poke(CharsetReg, OldCharset[0]);
    Poke(CharsetReg + 1, OldCharset[1]);
    Poke(CharsetReg + 2, OldCharset[2]);
    SetBorderColor(OldBorder);
    SetBackgroundColor(OldBackground);
    ClearScreen;
End;

End.
