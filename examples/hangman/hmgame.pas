(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Hangman's game state: the word list and the round being played
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit HmGame;

Interface

Const
    // Wrong guesses that lose a round: head, body, two arms, two legs
    MaxMisses = 6;

Type
    GuessResult = (GuessCorrect, GuessWrong, GuessRepeat, GuessIgnored);

Var
    // The round state
    Secret : String;
    // Letters guessed so far, right or wrong (there are no sets)
    Guessed : Array['A'..'Z'] Of Boolean;
    Misses : Integer;

    // Rounds won and lost this session
    Won, Lost : Integer;

Function LoadWords : Boolean;
Procedure ShuffleWords;
Function AllPlayed : Boolean;
Procedure Reshuffle;
Function NextSecret : String;
Procedure StartRound(w : String);
Function KeyToLetter(ch : Char) : Char;
Function Guess(ch : Char) : GuessResult;
Function RoundWon : Boolean;
Function RoundLost : Boolean;
Function InSecret(letter : Char) : Boolean;

Implementation

Const
    // The most words the game loads; the rest of the file is ignored.
    // A word takes about 13 bytes of the heap's 3.9K, and play needs
    // some room too.
    MaxWords = 220;
    MinWordLen = 3;
    MaxWordLen = 12;

Var
    Words : Array Of String;
    NumWords : Integer = 0;
    // The next word to play. The words are shuffled, so taking them in
    // order never repeats one until all have been played.
    NextWord : Integer = 0;
    // Letters of Secret not yet revealed, counting repeats
    LettersLeft : Integer;

// Returns a random number from 0 to 65535, from two reads of the
// MEGA65's hardware random number generator.
Function RandomWord : Word;
Var
    hi : Word;
Begin
    hi := Word(Peek($d7ef));
    RandomWord := (hi << 8) ! Word(Peek($d7ef));
End;

// Returns True if s is a usable word: MinWordLen to MaxWordLen
// letters and nothing else. s is already upper case.
Function IsUsableWord(s : String) : Boolean;
Var
    i, len : Integer;
    ok : Boolean;
Begin
    len := Length(s);
    ok := (len >= MinWordLen) And (len <= MaxWordLen);
    i := 1;
    While ok And (i <= len) Do Begin
        If (s[i] < 'A') Or (s[i] > 'Z') Then ok := False;
        Inc(i);
    End;
    IsUsableWord := ok;
End;

// Reads the "words" file once. Lines that aren't usable words are
// skipped. With store False it counts the usable words, up to
// MaxWords, in NumWords. With store True it puts the first NumWords
// of them in Words, which must have room for them. Returns False,
// after printing why, if the file can't be read.
Function ReadWords(store : Boolean) : Boolean;
Var
    f : Text;
    line : String;
    err : Word;
    count, limit : Integer;
    readFailed : Boolean;
Begin
    ReadWords := False;
    readFailed := False;
    count := 0;
    If store Then limit := NumWords Else limit := MaxWords;

    Assign(f, 'words');
    Reset(f);
    err := IOResult;
    If err <> 0 Then
        Writeln('Cannot open the words file (error ', err, ')')
    Else Begin
        While (Not readFailed) And (Not Eof(f))
            And (count < limit) Do Begin
            Readln(f, line);
            err := IOResult;
            If err <> 0 Then Begin
                Writeln('Cannot read the words file (error ', err, ')');
                readFailed := True;
            End Else Begin
                line := Trim(UpCase(line));
                If IsUsableWord(line) Then Begin
                    If store Then Words[count] := line;
                    Inc(count);
                End;
            End;
        End;
        Close(f);

        NumWords := count;
        ReadWords := Not readFailed;
    End;
End;

// Reads the "words" file into Words. The file is read twice: once to
// count the words, so SetLength makes the array once at its size, and
// once to store them. Growing the array as the words came in held the
// old and new arrays at once, and the heap ran out. Returns False,
// after printing why, if the file can't be read or holds no usable
// words.
Function LoadWords : Boolean;
Begin
    LoadWords := False;
    NumWords := 0;
    If ReadWords(False) Then Begin
        If NumWords = 0 Then
            Writeln('The words file has no usable words')
        Else Begin
            SetLength(Words, NumWords);
            If ReadWords(True) Then
                LoadWords := True
            Else
                NumWords := 0;
        End;
    End;
End;

// Shuffles Words (Fisher-Yates), so taking them in order never
// repeats a word.
Procedure ShuffleWords;
Var
    i, j : Integer;
    tmp : String;
Begin
    For i := NumWords - 1 DownTo 1 Do Begin
        j := Integer(RandomWord Mod Word(i + 1));
        tmp := Words[i];
        Words[i] := Words[j];
        Words[j] := tmp;
    End;
    NextWord := 0;
End;

// Returns True once every word has been played.
Function AllPlayed : Boolean;
Begin
    AllPlayed := NextWord >= NumWords;
End;

// Shuffles the words again. The word just played doesn't come first.
Procedure Reshuffle;
Var
    tmp : String;
Begin
    ShuffleWords;
    If (NumWords > 1) And (CompareStr(Words[0], Secret) = 0) Then Begin
        tmp := Words[0];
        Words[0] := Words[NumWords - 1];
        Words[NumWords - 1] := tmp;
    End;
End;

// Returns the next word to play.
Function NextSecret : String;
Begin
    NextSecret := Words[NextWord];
    Inc(NextWord);
End;

// Starts a round with word w: nothing guessed, no misses.
Procedure StartRound(w : String);
Var
    c : Char;
Begin
    Secret := w;
    For c := 'A' To 'Z' Do Guessed[c] := False;
    LettersLeft := Length(Secret);
    Misses := 0;
End;

// Returns ch in upper case if it is a letter, or Chr(0) if it isn't.
// Unshifted keys give lower case and shifted keys upper case.
Function KeyToLetter(ch : Char) : Char;
Begin
    If (ch >= 'a') And (ch <= 'z') Then
        KeyToLetter := Chr(Ord(ch) - Ord('a') + Ord('A'))
    Else If (ch >= 'A') And (ch <= 'Z') Then
        KeyToLetter := ch
    Else
        KeyToLetter := Chr(0);
End;

// Plays the letter on key ch. A letter guessed before costs nothing,
// and a key that isn't a letter is ignored.
Function Guess(ch : Char) : GuessResult;
Var
    letter : Char;
    i, found : Integer;
Begin
    letter := KeyToLetter(ch);
    If letter = Chr(0) Then
        Guess := GuessIgnored
    Else If Guessed[letter] Then
        Guess := GuessRepeat
    Else Begin
        Guessed[letter] := True;
        found := 0;
        For i := 1 To Length(Secret) Do
            If Secret[i] = letter Then Inc(found);
        If found > 0 Then Begin
            LettersLeft := LettersLeft - found;
            Guess := GuessCorrect;
        End Else Begin
            Inc(Misses);
            Guess := GuessWrong;
        End;
    End;
End;

Function RoundWon : Boolean;
Begin
    RoundWon := LettersLeft = 0;
End;

Function RoundLost : Boolean;
Begin
    RoundLost := Misses >= MaxMisses;
End;

// Returns True if letter is in Secret.
Function InSecret(letter : Char) : Boolean;
Var
    i : Integer;
    found : Boolean;
Begin
    found := False;
    For i := 1 To Length(Secret) Do
        If Secret[i] = letter Then found := True;
    InSecret := found;
End;

End.
