(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Chuck-a-luck's screen: the dice, the table of bets, the bankroll and
 * the messages
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit ClDraw;

Interface

Uses Screen, ClGame, ClSound;

Const
    // Colors
    ColorNote = 15;         // light grey
    ColorWarn = 10;         // light red
    ColorGood = 13;         // light green

Procedure DrawBoard;
Procedure DrawStatus;
Procedure DrawBets;
Procedure DrawRollBets;
Procedure DrawResult;
Procedure DrawKeys;
Procedure ShowMessage(msg : String; color : Byte);
Procedure ShowBox(line1, line2, line3 : String; color : Byte);
Procedure TumbleDice;
Procedure SetUpScreen;
Procedure RestoreScreen;

Implementation

Const
    // Screen positions (1-based)
    TitleCol = 29;
    TitleRow = 2;

    // The dice: a box around them, then each die's frame, 7 by 5
    DiceBoxCol = 4;
    DiceBoxRow = 4;
    DiceBoxWidth = 33;
    DiceBoxHeight = 7;
    DieCol = 8;             // The first die's frame
    DieRow = 5;
    DieStep = 9;            // From one die's frame to the next
    DieWidth = 7;
    DieHeight = 5;

    // The bankroll, the table total, the chip size and the best
    StatusBoxCol = 40;
    StatusBoxWidth = 38;
    StatusLabelCol = 44;
    StatusValueCol = 56;
    BankrollRow = 5;
    OnTableRow = 6;
    ChipRow = 7;
    BestRow = 8;

    // The number bets: a label row, a stake row and the odds
    NumBoxRow = 12;
    NumBoxHeight = 5;
    NumCol = 9;             // The first number's cell
    NumStep = 11;           // From one number's cell to the next
    NumLabelRow = 13;
    NumStakeRow = 14;
    NumOddsRow = 15;
    NumOddsCol = 14;

    // High, low, field and any triple
    OtherBoxRow = 18;
    OtherBoxHeight = 4;
    OtherLabelRow = 19;
    OtherStakeRow = 20;

    // Both bet boxes are this wide, under the dice and status
    TableCol = 4;
    TableWidth = 74;

    MessageCol = 4;
    MessageRow = 23;
    KeysCol = 4;
    KeysRow = 25;

    // The box over the table for the quit question and the game's end.
    // It covers the four middle number bets whole, and leaves the dice,
    // the status and the message line in view.
    BoxCol = 19;
    BoxRow = 11;
    BoxWidth = 43;
    BoxHeight = 7;
    BoxTextCol = 22;

    // Colors
    ColorTitle = 7;         // yellow
    ColorDice = 1;          // white
    ColorTumble = 12;       // grey, a die still tumbling
    ColorDiceBox = 14;      // light blue
    ColorStatusBox = 3;     // cyan
    ColorNumBox = 8;        // orange
    ColorOtherBox = 4;      // purple
    ColorLabel = 15;        // light grey
    ColorValue = 1;         // white
    ColorEmpty = 12;        // grey, a bet with no chips
    ColorStaked = 7;        // yellow, a bet with chips on it
    ColorWin = 13;          // light green
    ColorLose = 2;          // red

    // The pip, a filled circle in the upper case character set, and
    // the lines and corners of a box
    ScPip = $51;
    ScHLine = $40;
    ScVLine = $5D;
    ScTopLeft = $70;
    ScTopRight = $6E;
    ScBottomLeft = $6D;
    ScBottomRight = $7D;

    // Half the message line's width in spaces, to clear it
    HalfBlank = '                                     ';
    // The inside of the box's width in spaces, to clear it
    BoxBlank = '                                         ';

    // How long the dice tumble, in frames: each changes face every
    // TumbleStep frames, and they land at these frames, left to right
    TumbleStep = 2;
    LandFirst = 30;
    LandStep = 10;

    // The screen state the game changes, put back before it ends
    BorderReg = $D020;
    BackgroundReg = $D021;

Var
    // Each bet's column, by bet number. A number bet's label is over the
    // middle of its stake; the others' labels start at the stake.
    BetCols : Array[1..NumBets] Of Byte = (9, 20, 31, 42, 53, 64,
        7, 25, 41, 57);
    // The labels of high, low, field and any triple
    OtherLabels : Array[BetHigh..BetTriple] Of String = ('h high 1:1',
        'l low 1:1', 'f field 1:1', 't any triple 30:1');
    // The bets' names on the result line
    BetNames : Array[1..NumBets] Of String = ('1', '2', '3', '4', '5',
        '6', 'high', 'low', 'field', 'triple');

    // The screen as the game found it
    OldBorder, OldBackground : Byte;
    OldCols, OldRows : Byte;

// Draws a box w wide and h high with its top left corner at col and
// row, in color, with the PETSCII line characters. The inside is left
// as it is.
Procedure DrawBox(col, row, w, h, color : Byte);
Var
    right, bottom, i : Byte;
Begin
    right := col + w - 1;
    bottom := row + h - 1;
    SetTextColor(color);
    For i := col + 1 To right - 1 Do Begin
        DrawCharRaw(i, row, Chr(ScHLine));
        DrawCharRaw(i, bottom, Chr(ScHLine));
    End;
    For i := row + 1 To bottom - 1 Do Begin
        DrawCharRaw(col, i, Chr(ScVLine));
        DrawCharRaw(right, i, Chr(ScVLine));
    End;
    DrawCharRaw(col, row, Chr(ScTopLeft));
    DrawCharRaw(right, row, Chr(ScTopRight));
    DrawCharRaw(col, bottom, Chr(ScBottomLeft));
    DrawCharRaw(right, bottom, Chr(ScBottomRight));
End;

// Clears the message line.
Procedure ClearMessage;
Begin
    DrawText(MessageCol, MessageRow, HalfBlank);
    DrawText(MessageCol + Length(HalfBlank), MessageRow, HalfBlank);
End;

// Shows msg on the message line, in color.
Procedure ShowMessage(msg : String; color : Byte);
Begin
    ClearMessage;
    SetTextColor(color);
    DrawText(MessageCol, MessageRow, msg);
End;

// Draws a box over the table with three lines of text in it, the
// first in color and the others in ColorValue. Nothing under the box
// is kept: DrawBoard draws the table again once it goes.
Procedure ShowBox(line1, line2, line3 : String; color : Byte);
Var
    row : Byte;
Begin
    SetAttributes(0);
    DrawBox(BoxCol, BoxRow, BoxWidth, BoxHeight, ColorTitle);
    For row := BoxRow + 1 To BoxRow + BoxHeight - 2 Do
        DrawText(BoxCol + 1, row, BoxBlank);
    SetTextColor(color);
    DrawText(BoxTextCol, BoxRow + 2, line1);
    SetTextColor(ColorValue);
    DrawText(BoxTextCol, BoxRow + 3, line2);
    DrawText(BoxTextCol, BoxRow + 4, line3);
End;

// Draws a pip at col and row.
Procedure Pip(col, row : Byte);
Begin
    DrawCharRaw(col, row, Chr(ScPip));
End;

// Draws die n's face, 1 to 6, in color inside its frame: the inside
// is cleared and the pips placed on a 3 by 3 grid in its middle.
Procedure DrawFace(n, face, color : Byte);
Var
    left, top, right, bottom, mid, row : Byte;
Begin
    left := DieCol + (n - 1) * DieStep + 2;
    top := DieRow + 1;
    right := left + 2;
    bottom := top + 2;
    mid := left + 1;
    For row := top To bottom Do DrawText(left - 1, row, '     ');
    row := top + 1;
    SetTextColor(color);
    // The middle pip, on an odd face
    If (face = 1) Or (face = 3) Or (face = 5) Then Pip(mid, row);
    // The top left and bottom right corners, on every face but 1
    If face > 1 Then Begin
        Pip(left, top);
        Pip(right, bottom);
    End;
    // The other corners, on 4, 5 and 6
    If face > 3 Then Begin
        Pip(right, top);
        Pip(left, bottom);
    End;
    // The middle of each side, on 6
    If face = 6 Then Begin
        Pip(left, row);
        Pip(right, row);
    End;
End;

// Draws die n's frame, in color.
Procedure DrawDieFrame(n, color : Byte);
Begin
    DrawBox(DieCol + (n - 1) * DieStep, DieRow, DieWidth, DieHeight,
        color);
End;

// Draws the dice as they last landed.
Procedure DrawDice;
Var
    n : Byte;
Begin
    For n := 1 To 3 Do Begin
        DrawDieFrame(n, ColorDice);
        DrawFace(n, Dice[n], ColorDice);
    End;
End;

// Returns the bet's stake row.
Function StakeRow(bet : Byte) : Byte;
Begin
    If bet <= BetSix Then StakeRow := NumStakeRow
    Else StakeRow := OtherStakeRow;
End;

// Draws the bet's label in color, which shows the bet's state: no
// chips, chips on it, or what the last roll did to it.
Procedure ColorBet(bet, color : Byte);
Begin
    SetTextColor(color);
    If bet <= BetSix Then
        DrawText(BetCols[bet] + 2, NumLabelRow, WriteStr(bet))
    Else
        DrawText(BetCols[bet], OtherLabelRow, OtherLabels[bet]);
End;

// Draws stake chips as the bet's stake, [nnn], or [   ] for none, in
// color with the attributes set.
Procedure DrawStake(bet : Byte; stake : Cardinal; color : Byte);
Begin
    SetTextColor(color);
    If stake = 0 Then
        DrawText(BetCols[bet], StakeRow(bet), '[   ]')
    Else
        DrawText(BetCols[bet], StakeRow(bet),
            '[' + WriteStr(stake:3) + ']');
End;

// Draws the stakes on the table, the bets with chips in ColorStaked.
Procedure DrawBets;
Var
    bet : Byte;
Begin
    SetAttributes(0);
    For bet := 1 To NumBets Do
        If Stakes[bet] > 0 Then Begin
            DrawStake(bet, Stakes[bet], ColorStaked);
            ColorBet(bet, ColorStaked);
        End Else Begin
            DrawStake(bet, 0, ColorEmpty);
            ColorBet(bet, ColorEmpty);
        End;
End;

// Draws the last roll's bets: a winner's stake blinks and it and its
// label are ColorWin, a loser's are ColorLose.
Procedure DrawRollBets;
Var
    bet : Byte;
Begin
    For bet := 1 To NumBets Do
        If LastStakes[bet] = 0 Then Begin
            DrawStake(bet, 0, ColorEmpty);
            ColorBet(bet, ColorEmpty);
        End Else If RollWins[bet] > 0 Then Begin
            SetAttributes(AttrBlink);
            DrawStake(bet, LastStakes[bet], ColorWin);
            SetAttributes(0);
            ColorBet(bet, ColorWin);
        End Else Begin
            DrawStake(bet, LastStakes[bet], ColorLose);
            ColorBet(bet, ColorLose);
        End;
End;

// Draws a value right aligned in the status box.
Procedure DrawValue(row : Byte; value : Cardinal);
Begin
    SetTextColor(ColorValue);
    DrawText(StatusValueCol, row, WriteStr(value:5));
End;

// Draws the bankroll, the table total, the chip size and the best.
Procedure DrawStatus;
Begin
    DrawValue(BankrollRow, Bankroll);
    DrawValue(OnTableRow, TableTotal);
    DrawValue(ChipRow, ChipSize);
    DrawValue(BestRow, Best);
End;

// Shows the dice and each bet's result on the message line:
// "rolled 3 2 1:  3: +15  1: -5". If every bet doesn't fit, the wins
// and losses are totalled instead. The line is green for a roll that
// paid back more than it staked, red for less.
Procedure DrawResult;
Var
    bet : Byte;
    msg, bets : String;
    won, lost : Cardinal;
Begin
    msg := 'rolled ' + WriteStr(Dice[1]) + ' ' + WriteStr(Dice[2]) + ' ' +
        WriteStr(Dice[3]) + ':';
    bets := '';
    won := 0;
    lost := 0;
    For bet := 1 To NumBets Do
        If LastStakes[bet] > 0 Then Begin
            If Length(bets) < TableWidth Then Begin
                bets := bets + '  ' + BetNames[bet];
                If RollWins[bet] > 0 Then
                    bets := bets + ': +' + WriteStr(RollWins[bet])
                Else
                    bets := bets + ': -' + WriteStr(LastStakes[bet]);
            End;
            If RollWins[bet] > 0 Then won := won + RollWins[bet]
            Else lost := lost + LastStakes[bet];
        End;
    If Length(msg) + Length(bets) <= TableWidth Then
        msg := msg + bets
    Else
        msg := msg + '  won ' + WriteStr(won) + ', lost ' + WriteStr(lost);
    If RollBack > RollStaked Then
        ShowMessage(msg, ColorGood)
    Else If RollBack < RollStaked Then
        ShowMessage(msg, ColorWarn)
    Else
        ShowMessage(msg, ColorNote);
End;

// Tumbles the dice to the faces in Dice: each changes face every
// TumbleStep frames, with a rattle, then they land one at a time, left
// to right, each with a thud. The music stops for the tumble.
Procedure TumbleDice;
Var
    frame, n, landed : Byte;
Begin
    TumbleBegin;
    For n := 1 To 3 Do DrawDieFrame(n, ColorTumble);
    landed := 0;
    For frame := 1 To LandFirst + 2 * LandStep Do Begin
        WaitVBlank;
        If frame = LandFirst + landed * LandStep Then Begin
            Inc(landed);
            DrawDieFrame(landed, ColorDice);
            DrawFace(landed, Dice[landed], ColorDice);
            SfxLand;
        End;
        If (frame Mod TumbleStep = 0) And (landed < 3) Then Begin
            For n := landed + 1 To 3 Do
                DrawFace(n, RollDie, ColorTumble);
            SfxRattle;
        End;
    End;
End;

// Draws the keys on the bottom line. M names what it will do to the
// music, so the line shows whether it is on.
Procedure DrawKeys;
Begin
    SetTextColor(ColorLabel);
    DrawText(KeysCol, KeysRow,
        'return: roll  c: chip  x: clear  a: again  m: music');
    If MusicOn Then DrawText(KeysCol + 52, KeysRow, 'off  q: quit')
    Else DrawText(KeysCol + 52, KeysRow, 'on   q: quit');
End;

// Draws the title, the boxes, the labels, the dice, the status, the
// bets and the keys, on a cleared screen.
Procedure DrawBoard;
Begin
    ClearScreen;
    SetAttributes(0);
    SetTextColor(ColorTitle);
    DrawText(TitleCol, TitleRow, 'c h u c k - a - l u c k');

    DrawBox(DiceBoxCol, DiceBoxRow, DiceBoxWidth, DiceBoxHeight,
        ColorDiceBox);
    DrawBox(StatusBoxCol, DiceBoxRow, StatusBoxWidth, DiceBoxHeight,
        ColorStatusBox);
    DrawBox(TableCol, NumBoxRow, TableWidth, NumBoxHeight, ColorNumBox);
    DrawBox(TableCol, OtherBoxRow, TableWidth, OtherBoxHeight,
        ColorOtherBox);

    SetTextColor(ColorLabel);
    DrawText(StatusLabelCol, BankrollRow, 'bankroll:');
    DrawText(StatusLabelCol, OnTableRow, 'on table:');
    DrawText(StatusLabelCol, ChipRow, 'chip:');
    DrawText(StatusLabelCol, BestRow, 'best:');
    DrawText(NumOddsCol, NumOddsRow,
        'a number pays 1:1 on one die, 2:1 on two, 10:1 on three');
    DrawKeys;

    DrawDice;
    DrawStatus;
    DrawBets;
End;

// Keeps the screen size and colors the game changes, then sets the
// game's: 80 by 25, upper case, black, with the cursor off.
Procedure SetUpScreen;
Begin
    GetScreenSize(OldCols, OldRows);
    OldBorder := Peek(BorderReg);
    OldBackground := Peek(BackgroundReg);

    SetScreenSize(80, 25);
    SetUpperCase;
    SetBackgroundColor(0);
    SetBorderColor(0);
    CursorOff;
End;

// Puts back what SetUpScreen kept and clears the screen for BASIC. The
// size goes first, since changing it can reset the rest.
Procedure RestoreScreen;
Begin
    SetAttributes(0);
    SetScreenSize(OldCols, OldRows);
    SetBorderColor(OldBorder);
    SetBackgroundColor(OldBackground);
    ClearScreen;
End;

End.
