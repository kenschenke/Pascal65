(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Chuck-a-luck's game rules: the dice, the bets and what they pay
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

Function RollDie : Byte;
Function Payout(d1, d2, d3, bet : Byte; stake : Cardinal) : Cardinal;

Implementation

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

End.
