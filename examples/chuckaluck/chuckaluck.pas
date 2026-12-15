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
// screen (ClDraw) and this program, which plays the betting turns and
// the rolls.

Uses ClGame, ClDraw;

Var
    // True once the player has quit
    Quit : Boolean;
    // True while the message line holds a warning, which the next key
    // that works clears
    Warned : Boolean;

// Shows a warning on the message line.
Procedure Warn(msg : String);
Begin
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

// Puts a chip on bet, or says why it can't.
Procedure BetChip(bet : Byte);
Var
    res : PlaceResult;
Begin
    res := PlaceChip(bet);
    If res = PlaceOk Then
        TableChanged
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
        TableChanged
    Else If res = AgainNone Then
        Warn('there is no last roll yet')
    Else
        Warn('your bankroll cannot cover the last bets');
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
End;

// Asks whether to quit and sets Quit if the answer is yes.
Procedure AskQuit;
Var
    ch : Char;
Begin
    ShowMessage('quit? (y/n)', ColorNote);
    Repeat
        ch := GetKey;
    Until (ch = 'y') Or (ch = 'Y') Or (ch = 'n') Or (ch = 'N');
    Quit := (ch = 'y') Or (ch = 'Y');
    ShowMessage('', ColorNote);
    Warned := False;
End;

// Plays betting turns and rolls until the player is broke or quits.
Procedure PlayGame;
Var
    ch : Char;
Begin
    NewGame;
    Quit := False;
    Warned := False;
    DrawBoard;
    ShowMessage('place your bets', ColorNote);
    While (Not Quit) And (Bankroll > 0) Do Begin
        ch := GetKey;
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
            'q', 'Q': AskQuit;
        End;
    End;

    If Bankroll = 0 Then Begin
        Warn('you are broke!  best bankroll ' + WriteStr(Best) +
            '.  press a key');
        ch := GetKey;
    End;
End;

Begin
    SetUpScreen;
    PlayGame;
    RestoreScreen;
End.
