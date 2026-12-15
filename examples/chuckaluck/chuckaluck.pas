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

// The game is in parts: the rules and the game's state (ClGame) and
// this program, which plays the betting turns and the rolls. For now
// it plays in plain text.

Uses ClGame;

Var
    // Each bet's name, by bet number
    BetNames : Array[1..10] Of String = ('1', '2', '3', '4', '5', '6',
        'high', 'low', 'field', 'any triple');
    // True once the player has quit
    Quit : Boolean;

// Prints the keys.
Procedure ShowKeys;
Begin
    Writeln('1-6 h l f t: bet a chip  c: chip size  x: clear');
    Writeln('a: same again  return: roll  q: quit');
End;

// Prints the bankroll, the table total, the chip size, the best and
// the bets on the table.
Procedure ShowTable;
Var
    bet : Byte;
    any : Boolean;
Begin
    Writeln('bankroll ', Bankroll, '  on table ', TableTotal,
        '  chip ', ChipSize, '  best ', Best);
    Write('bets:');
    any := False;
    For bet := 1 To NumBets Do
        If Stakes[bet] > 0 Then Begin
            Write(' ', BetNames[bet], '=', Stakes[bet]);
            any := True;
        End;
    If Not any Then Write(' none');
    Writeln;
End;

// Puts a chip on bet, or says why it can't.
Procedure BetChip(bet : Byte);
Var
    res : PlaceResult;
Begin
    res := PlaceChip(bet);
    If res = PlaceOk Then
        ShowTable
    Else If res = PlaceBroke Then
        Writeln('your bankroll cannot cover that chip')
    Else
        Writeln('that bet is full (', MaxStake, ')');
End;

// Places the last roll's bets again, or says why it can't.
Procedure SameAgain;
Var
    res : AgainResult;
Begin
    res := BetAgain;
    If res = AgainOk Then
        ShowTable
    Else If res = AgainNone Then
        Writeln('there is no last roll yet')
    Else
        Writeln('your bankroll cannot cover the last bets');
End;

// Rolls, with at least one chip on the table, and prints the dice,
// each bet's result and what the roll staked and paid back, so the
// bankroll can be checked against them.
Procedure RollDice;
Var
    bet : Byte;
    before : Cardinal;
Begin
    before := Bankroll;
    Roll;
    Writeln;
    Writeln('you rolled ', Dice[1], ' ', Dice[2], ' ', Dice[3]);
    For bet := 1 To NumBets Do
        If LastStakes[bet] > 0 Then Begin
            Write('  ', BetNames[bet], ': ', LastStakes[bet]);
            If RollWins[bet] > 0 Then
                Writeln(' won ', RollWins[bet])
            Else
                Writeln(' lost');
        End;
    Writeln('bankroll ', before, ' - ', RollStaked, ' + ', RollBack,
        ' = ', Bankroll);
    Writeln;
    If Bankroll > 0 Then Begin
        ShowKeys;
        ShowTable;
    End;
End;

// Asks whether to quit and sets Quit if the answer is yes.
Procedure AskQuit;
Var
    ch : Char;
Begin
    Writeln('quit? (y/n)');
    Repeat
        ch := GetKey;
    Until (ch = 'y') Or (ch = 'Y') Or (ch = 'n') Or (ch = 'N');
    Quit := (ch = 'y') Or (ch = 'Y');
    If Not Quit Then ShowTable;
End;

// Plays betting turns and rolls until the player is broke or quits.
Procedure PlayGame;
Var
    ch : Char;
Begin
    NewGame;
    Quit := False;
    ShowKeys;
    ShowTable;
    While (Not Quit) And (Bankroll > 0) Do Begin
        ch := GetKey;
        If ch = Chr(13) Then Begin
            If TableTotal = 0 Then
                Writeln('place a bet first')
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
                ShowTable;
            End;
            'x', 'X': Begin
                ClearTable;
                ShowTable;
            End;
            'a', 'A': SameAgain;
            'q', 'Q': AskQuit;
        End;
    End;

    If Bankroll = 0 Then Writeln('you are broke!');
    Writeln('best bankroll ', Best);
End;

Begin
    Writeln('chuck-a-luck');
    Writeln;
    PlayGame;
End.
