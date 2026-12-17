(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Chuck-a-luck: bet on three dice tumbling in a cage
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Program ChuckALuck;
(* $StaticRuntime *)

// The game is in parts: the rules and the game's state (ClGame), the
// screen (ClDraw), the music and sound effects (ClSound) and this
// program, which plays the betting turns and the rolls.

Uses ClGame, ClDraw, ClSound;

Var
    // True once the player has quit
    Quit : Boolean;
    // True while the message line holds a warning, which the next key
    // that works clears
    Warned : Boolean;

// Shows a warning on the message line, with a buzz.
Procedure Warn(msg : String);
Begin
    SfxBuzz;
    ShowMessage(msg, ColorWarn);
    Warned := True;
End;

// Clears a warning from the message line, if it holds one.
Procedure ClearWarning;
Begin
    If Warned Then ShowMessage('', ColorNote);
    Warned := False;
End;

// Draws the table and the status after the bets changed.
Procedure TableChanged;
Begin
    ClearWarning;
    DrawBets;
    DrawStatus;
End;

// Draws the table and the status after chips were placed, with a click.
Procedure ChipsPlaced;
Begin
    SfxChip;
    TableChanged;
End;

// Puts a chip on bet, or says why it can't.
Procedure BetChip(bet : Byte);
Var
    res : PlaceResult;
Begin
    res := PlaceChip(bet);
    If res = PlaceOk Then
        ChipsPlaced
    Else If res = PlaceBroke Then
        Warn('your bankroll cannot cover that chip')
    Else
        Warn('that bet is full (' + WriteStr(MaxStake) + ')');
End;

// Places the last roll's bets again, or says why it can't.
Procedure SameAgain;
Var
    res : AgainResult;
Begin
    res := BetAgain;
    If res = AgainOk Then
        ChipsPlaced
    Else If res = AgainNone Then
        Warn('there is no last roll yet')
    Else
        Warn('your bankroll cannot cover the last bets');
End;

// Plays the roll's sound: broke, a triple, a win (big when it won more
// than the stakes again) or a loss. A roll that paid back its stakes
// exactly is quiet. Then the tune starts again once the sound ends,
// unless the game is over.
Procedure RollSound;
Begin
    If Bankroll = 0 Then
        JingleBroke
    Else Begin
        If (Dice[1] = Dice[2]) And (Dice[2] = Dice[3]) Then
            JingleTriple
        Else If RollBack > RollStaked Then
            JingleWon(RollBack - RollStaked > RollStaked)
        Else If RollBack < RollStaked Then
            SfxLost;
        TuneLater;
    End;
End;

// Rolls, with at least one chip on the table: the dice tumble and land,
// then the bets show what they won or lost and the message line names
// each bet's result.
Procedure RollDice;
Begin
    Warned := False;
    ShowMessage('', ColorNote);
    Roll;
    DrawStatus;
    TumbleDice;
    DrawRollBets;
    DrawResult;
    DrawStatus;
    RollSound;
End;

// Turns the music on or off and shows it on the bottom line.
Procedure Music;
Begin
    ToggleMusic;
    DrawKeys;
End;

// Waits for Y or N and returns True for Y. Other keys are ignored.
Function YesNo : Boolean;
Var
    ch : Char;
Begin
    Repeat
        ch := WaitKey;
    Until (ch = 'y') Or (ch = 'Y') Or (ch = 'n') Or (ch = 'N');
    YesNo := (ch = 'y') Or (ch = 'Y');
End;

// Draws the table afresh for a betting turn.
Procedure ShowTable;
Begin
    DrawBoard;
    ShowMessage('place your bets', ColorNote);
    Warned := False;
End;

// Asks in a box whether to quit, and sets Quit if the answer is yes.
// Otherwise the table is drawn again in place of the box, with the
// bets as they were.
Procedure AskQuit;
Begin
    ShowBox('quit this game?', '', 'y: quit   n: keep playing', ColorWarn);
    Quit := YesNo;
    If Quit Then StopTune Else ShowTable;
End;

// Shows the game's end in a box, with the session's best bankroll,
// and returns True to play again.
Function PlayAgain : Boolean;
Var
    title : String;
    color : Byte;
Begin
    If Bankroll = 0 Then Begin
        title := 'you are broke!';
        color := ColorWarn;
    End Else Begin
        title := 'game over';
        color := ColorNote;
    End;
    ShowBox(title, 'best bankroll this session: ' + WriteStr(Best),
        'play again? (y/n)', color);
    PlayAgain := YesNo;
End;

// Plays betting turns and rolls until the player is broke or quits.
Procedure PlayGame;
Var
    ch : Char;
Begin
    NewGame;
    Quit := False;
    ShowTable;
    TuneLater;
    While (Not Quit) And (Bankroll > 0) Do Begin
        ch := WaitKey;
        If ch = Chr(13) Then Begin
            If TableTotal = 0 Then
                Warn('place a bet first')
            Else
                RollDice;
        End Else Case ch Of
            '1', '2', '3', '4', '5', '6':
                BetChip(Byte(Ord(ch) - 48));
            'h', 'H': BetChip(BetHigh);
            'l', 'L': BetChip(BetLow);
            'f', 'F': BetChip(BetField);
            't', 'T': BetChip(BetTriple);
            'c', 'C': Begin
                NextChip;
                ClearWarning;
                DrawStatus;
            End;
            'x', 'X': Begin
                ClearTable;
                TableChanged;
            End;
            'a', 'A': SameAgain;
            'm', 'M': Music;
            'q', 'Q': AskQuit;
        End;
    End;
End;

Begin
    SetUpScreen;
    Repeat
        PlayGame;
    Until Not PlayAgain;
    StopTune;
    RestoreScreen;
End.
