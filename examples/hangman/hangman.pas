(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Hangman: guess the word one letter at a time
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Program Hangman;
(* $StaticRuntime *)

// The game is in four parts: the game state (HmGame), the music and
// sound effects (HmSound), the screen (HmDraw) and this program, which
// plays the rounds. The compiler compiles each unit on its own first, so
// no compile has to hold the whole game at once.

Uses HmGame, HmSound, HmDraw;

Var
    // A key pressed to go on, whatever it is
    AnyKey : Char;

// The 1 key during a round turns the music off or on.
Procedure ToggleMusic;
Begin
    MusicOn := Not MusicOn;
    If MusicOn Then StartTune Else StopTune;
    DrawMusic(MusicOn);
End;

// Plays one round with word w, until it is won or lost.
Procedure PlayRound(w : String);
Var
    ch, letter : Char;
    res : GuessResult;
Begin
    StartRound(w);
    DrawBoard;
    DrawMusic(MusicOn);
    StartTune;
    While (Not RoundWon) And (Not RoundLost) Do Begin
        ShowPrompt('press a letter', ColorPrompt);
        Repeat
            ch := WaitKey;
            If ch = '1' Then ToggleMusic;
            res := Guess(ch);
        Until res <> GuessIgnored;
        letter := KeyToLetter(ch);
        If res = GuessCorrect Then Begin
            SfxCorrect;
            ShowMessage('yes! ', ColorHit, letter);
            DrawWord(False);
            DrawGuessed;
        End Else If res = GuessWrong Then Begin
            SfxWrong;
            ShowMessage('no ', ColorMiss, letter);
            DrawPart(Misses);
            DrawGuessed;
            DrawMisses;
        End Else Begin
            SfxRepeat;
            ShowMessage('already guessed ', ColorBlank, letter);
        End;
    End;

    ClearMessage;
    If RoundWon Then Begin
        Inc(Won);
        JingleWon;
        ShowPrompt('you win!', ColorHit);
    End Else Begin
        Inc(Lost);
        JingleLost;
        DrawWord(True);
        ShowPrompt('you lose! the word was ' + LowerCase(Secret), ColorMiss);
    End;
    DrawScore;
End;

// Returns the next word to play. Once every word has been played, it
// says so with the fanfare and shuffles the list again.
Function TakeWord : String;
Begin
    If AllPlayed Then Begin
        JingleWon;
        ShowPrompt('you have played every word!', ColorTitle);
        ShowNote('press a key to shuffle them');
        AnyKey := WaitKey;
        Reshuffle;
    End;
    TakeWord := NextSecret;
End;

// Asks whether to play another round: Y plays again and N quits. The
// 1 key sets the music for the next round without starting the tune,
// so the jingle plays on. Other keys are ignored.
Function PlayAgain : Boolean;
Var
    ch : Char;
    answered : Boolean;
Begin
    ShowNote('play again? (y/n)');
    answered := False;
    Repeat
        ch := WaitKey;
        If (ch = 'y') Or (ch = 'Y') Then Begin
            PlayAgain := True;
            answered := True;
        End Else If (ch = 'n') Or (ch = 'N') Then Begin
            PlayAgain := False;
            answered := True;
        End Else If ch = '1' Then Begin
            MusicOn := Not MusicOn;
            DrawMusic(MusicOn);
        End;
    Until answered;
End;

Begin
    Writeln('Loading words...');
    If LoadWords Then Begin
        ShuffleWords;
        SetUpScreen;
        Won := 0;
        Lost := 0;
        Repeat
            PlayRound(TakeWord);
        Until Not PlayAgain;
        RestoreScreen;
    End;
End.
