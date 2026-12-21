(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Chuck-a-luck's phase 1 check: every bet against every roll of
 * three dice, then how often each face comes up
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Program ClCheck;
(* $StaticRuntime *)

Uses ClGame;

Const
    NumRolls = 6000;

Var
    // Wins and winnings of each bet over the 216 rolls, staking 1
    Wins, Winnings : Array[1..10] Of Integer;
    // What they must be. A number wins on one die 75 times (paying
    // 75), on two 15 times (paying 30) and on three once (paying 10).
    // High and low win 105 times, field 91 and any triple 6.
    WantWins : Array[1..10] Of Integer =
        (91, 91, 91, 91, 91, 91, 105, 105, 91, 6);
    WantWinnings : Array[1..10] Of Integer =
        (115, 115, 115, 115, 115, 115, 105, 105, 91, 180);
    // How often each face came up in NumRolls rolls
    Faces : Array[1..6] Of Integer;
    d1, d2, d3, bet : Byte;
    w : Cardinal;
    i, mismatches : Integer;

Begin
    Writeln('Chuck-a-luck payout check');
    Writeln;

    For bet := 1 To NumBets Do Begin
        Wins[bet] := 0;
        Winnings[bet] := 0;
    End;

    For d1 := 1 To 6 Do
        For d2 := 1 To 6 Do
            For d3 := 1 To 6 Do
                For bet := 1 To NumBets Do Begin
                    w := Payout(d1, d2, d3, bet, 1);
                    If w > 0 Then Begin
                        Inc(Wins[bet]);
                        Winnings[bet] := Winnings[bet] + Integer(w);
                    End;
                End;

    Writeln('Bet  Wins Want  Paid Want');
    mismatches := 0;
    For bet := 1 To NumBets Do Begin
        Write(bet:3, Wins[bet]:6, WantWins[bet]:5,
            Winnings[bet]:6, WantWinnings[bet]:5);
        If (Wins[bet] <> WantWins[bet])
            Or (Winnings[bet] <> WantWinnings[bet]) Then Begin
            Write('  MISMATCH');
            Inc(mismatches);
        End;
        Writeln;
    End;
    If mismatches = 0 Then
        Writeln('No mismatches')
    Else
        Writeln(mismatches, ' mismatches');

    Writeln;
    Writeln('Faces in ', NumRolls, ' rolls (about 1000 each)');
    For i := 1 To 6 Do Faces[i] := 0;
    For i := 1 To NumRolls Do Begin
        d1 := RollDie;
        Inc(Faces[d1]);
    End;
    For i := 1 To 6 Do Writeln(i:3, Faces[i]:6);
End.
