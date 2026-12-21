(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Chuck-a-luck's game rules: the dice, the bets and what they pay,
 * and the game's state: the bankroll, the table and the last roll
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit ClGame;

Interface

Const
    // The bets. A number bet's number is its face.
    BetOne = 1;
    BetSix = 6;
    BetHigh = 7;
    BetLow = 8;
    BetField = 9;
    BetTriple = 10;
    NumBets = 10;

    // What each bet pays for each chip staked (x:1)
    PayOneDie = 1;          // a number on one die
    PayTwoDice = 2;         // a number on two dice
    PayThreeDice = 10;      // a number on all three dice
    PayHigh = 1;
    PayLow = 1;
    PayField = 1;
    PayTriple = 30;

    // High is a total of HighMin or more, low LowMax or less, neither
    // on a triple. Field wins outside FieldMin to FieldMax.
    HighMin = 11;
    LowMax = 10;
    FieldMin = 8;
    FieldMax = 12;

    // The bankroll at the start of a game, the most it can hold (so it
    // fits its field) and the most one bet can hold
    StartBankroll = 100;
    MaxBankroll = 99999;
    MaxStake = 999;

    // How many chip sizes there are (1, 5, 10 and 25)
    NumChips = 4;

Type
    // What placing a chip did: placed it, or refused it because the
    // bankroll can't cover the table with it or the bet is full
    PlaceResult = (PlaceOk, PlaceBroke, PlaceFull);
    // What betting the same again did: placed the last roll's bets, or
    // refused because there was no roll yet or the bankroll can't
    // cover them
    AgainResult = (AgainOk, AgainNone, AgainBroke);

Var
    // Chips the player has, counting those on the table
    Bankroll : Cardinal;
    // The highest the bankroll has been this session
    Best : Cardinal;
    // The chips on each bet
    Stakes : Array[1..NumBets] Of Cardinal;
    // The chip size, as an index into the sizes (1 to NumChips)
    ChipIdx : Byte;

    // The last roll: its dice, the bets it settled, what each won (not
    // counting the stake), the chips staked and what it paid back (the
    // winners' stakes and winnings)
    Dice : Array[1..3] Of Byte;
    LastStakes : Array[1..NumBets] Of Cardinal;
    RollWins : Array[1..NumBets] Of Cardinal;
    RollStaked, RollBack : Cardinal;

Function RollDie : Byte;
Function Payout(d1, d2, d3, bet : Byte; stake : Cardinal) : Cardinal;
Procedure NewGame;
Function ChipSize : Cardinal;
Procedure NextChip;
Function TableTotal : Cardinal;
Function PlaceChip(bet : Byte) : PlaceResult;
Procedure ClearTable;
Function BetAgain : AgainResult;
Procedure Roll;

Implementation

Var
    ChipSizes : Array[1..NumChips] Of Cardinal = (1, 5, 10, 25);

// Returns a die's face, 1 to 6, from the MEGA65's hardware random
// number generator. Values of 252 and up are thrown away, so every
// face is equally likely (252 is 42 sixes).
Function RollDie : Byte;
Var
    v : Byte;
Begin
    Repeat
        v := Peek($d7ef);
    Until v < 252;
    RollDie := (v Mod 6) + 1;
End;

// Returns what bet wins with dice d1, d2 and d3 and stake chips on
// it, not counting the stake itself: 0 if the bet loses. This is the
// only place the rules live.
Function Payout(d1, d2, d3, bet : Byte; stake : Cardinal) : Cardinal;
Var
    matches, total : Byte;
    triple : Boolean;
    pays : Byte;
Begin
    triple := (d1 = d2) And (d2 = d3);
    total := d1 + d2 + d3;
    pays := 0;

    If (bet >= BetOne) And (bet <= BetSix) Then Begin
        matches := 0;
        If d1 = bet Then Inc(matches);
        If d2 = bet Then Inc(matches);
        If d3 = bet Then Inc(matches);
        Case matches Of
            1: pays := PayOneDie;
            2: pays := PayTwoDice;
            3: pays := PayThreeDice;
        End;
    End Else Case bet Of
        BetHigh:
            If (Not triple) And (total >= HighMin) Then pays := PayHigh;
        BetLow:
            If (Not triple) And (total <= LowMax) Then pays := PayLow;
        BetField:
            If (total < FieldMin) Or (total > FieldMax) Then
                pays := PayField;
        BetTriple:
            If triple Then pays := PayTriple;
    End;

    Payout := stake * pays;
End;

// Starts a game: the starting bankroll, an empty table, no last roll
// and the smallest chip. Best is kept for the session.
Procedure NewGame;
Var
    i : Byte;
Begin
    Bankroll := StartBankroll;
    If Best < Bankroll Then Best := Bankroll;
    For i := 1 To NumBets Do Begin
        Stakes[i] := 0;
        LastStakes[i] := 0;
        RollWins[i] := 0;
    End;
    For i := 1 To 3 Do Dice[i] := 1;
    RollStaked := 0;
    RollBack := 0;
    ChipIdx := 1;
End;

// Returns the chip size in use.
Function ChipSize : Cardinal;
Begin
    ChipSize := ChipSizes[ChipIdx];
End;

// Moves to the next chip size, and after the largest to the smallest.
Procedure NextChip;
Begin
    If ChipIdx >= NumChips Then ChipIdx := 1 Else Inc(ChipIdx);
End;

// Returns the chips on the table.
Function TableTotal : Cardinal;
Var
    bet : Byte;
    total : Cardinal;
Begin
    total := 0;
    For bet := 1 To NumBets Do total := total + Stakes[bet];
    TableTotal := total;
End;

// Puts one chip of the chip size on bet, unless the table would then
// hold more than the bankroll or the bet more than MaxStake.
Function PlaceChip(bet : Byte) : PlaceResult;
Var
    chip : Cardinal;
Begin
    chip := ChipSize;
    If TableTotal + chip > Bankroll Then
        PlaceChip := PlaceBroke
    Else If Stakes[bet] + chip > MaxStake Then
        PlaceChip := PlaceFull
    Else Begin
        Stakes[bet] := Stakes[bet] + chip;
        PlaceChip := PlaceOk;
    End;
End;

// Takes every chip off the table, back to the player.
Procedure ClearTable;
Var
    bet : Byte;
Begin
    For bet := 1 To NumBets Do Stakes[bet] := 0;
End;

// Puts the last roll's bets on the table in place of what is there,
// if there was a roll and the bankroll covers them.
Function BetAgain : AgainResult;
Var
    bet : Byte;
Begin
    If RollStaked = 0 Then
        BetAgain := AgainNone
    Else If RollStaked > Bankroll Then
        BetAgain := AgainBroke
    Else Begin
        For bet := 1 To NumBets Do Stakes[bet] := LastStakes[bet];
        BetAgain := AgainOk;
    End;
End;

// Rolls with the bets on the table, which must hold at least one chip:
// takes the stakes from the bankroll, rolls the three dice, pays each
// winning bet its stake and winnings and clears the table. The roll is
// left in Dice, LastStakes, RollWins, RollStaked and RollBack.
Procedure Roll;
Var
    bet : Byte;
    win : Cardinal;
Begin
    RollStaked := TableTotal;
    Bankroll := Bankroll - RollStaked;
    For bet := 1 To NumBets Do Begin
        LastStakes[bet] := Stakes[bet];
        Stakes[bet] := 0;
    End;

    Dice[1] := RollDie;
    Dice[2] := RollDie;
    Dice[3] := RollDie;

    RollBack := 0;
    For bet := 1 To NumBets Do Begin
        win := 0;
        If LastStakes[bet] > 0 Then Begin
            win := Payout(Dice[1], Dice[2], Dice[3], bet, LastStakes[bet]);
            If win > 0 Then RollBack := RollBack + LastStakes[bet] + win;
        End;
        RollWins[bet] := win;
    End;

    Bankroll := Bankroll + RollBack;
    If Bankroll > MaxBankroll Then Bankroll := MaxBankroll;
    If Bankroll > Best Then Best := Bankroll;
End;

End.
