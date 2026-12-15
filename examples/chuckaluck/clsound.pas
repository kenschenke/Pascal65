(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Chuck-a-luck's music and sound effects
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit ClSound;

Interface

Uses Sound;

Var
    // True while the tune plays during the betting. The M key changes it.
    MusicOn : Boolean = True;

Procedure StopTune;
Procedure TuneLater;
Procedure ToggleMusic;
Procedure SfxChip;
Procedure SfxBuzz;
Procedure TumbleBegin;
Procedure SfxRattle;
Procedure SfxLand;
Procedure SfxLost;
Procedure JingleWon(big : Boolean);
Procedure JingleTriple;
Procedure JingleBroke;
Function WaitKey : Char;

Implementation

// Sounds play on SID 1 (the right channel) and the same voice of SID 3
// (the left), so they come from both speakers. The music's melody and
// bass are on voices 1 and 2, and the effects on voice 3. The helpers
// below make each call on a voice and its twin, LeftStep voices on, in
// a loop: the calls take room, and the game only just fits. While the
// dice tumble the music is stopped, so a die landing thuds on the bass
// voices and the rattle goes on over it.
//
// An array's initial values must be literals, so the sequences are
// numbers. A note (0-95, octave * 12 + note) is followed by its length
// in ticks. The commands are 96 SeqRest, 97 SeqWave, 98 SeqEnvelope,
// 99 SeqTempo, 100 SeqPulse, 101 SeqLoop and 102 SeqEnd. A tick here is
// 3 frames, a sixteenth note, so 4 is a quarter note.

Const
    // Voices on SID 1 (right). Each one's twin on SID 3 (left) is
    // LeftStep voices on: 7, 8 and 9.
    MelodyVoice = 1;
    BassVoice = 2;
    FxVoice = 3;
    LeftStep = 6;
    VicCtrl1 = $D011;       // Bit 7 is bit 8 of the raster line
    // The broke jingle's "wah": a swing of 1.5% each way, 3 frames a
    // swing
    BrokeVibratoDepth = 15;
    BrokeVibratoFrames = 3;
    // Where each sequence starts in Seqs
    TuneMelodyAt = 1;
    TuneBassAt = 56;
    WinMelodyAt = 110;
    WinBassAt = 127;
    BigWinMelodyAt = 139;
    BigWinBassAt = 164;
    TripleMelodyAt = 178;
    TripleBassAt = 209;
    BrokeMelodyAt = 227;
    BrokeBassAt = 243;

Var
    // True while the tune waits for the roll's sounds to end
    TunePending : Boolean = False;

    // The sequences, one after another in one array, since each array
    // takes code and heap of its own. Each starts at its ...At index.
    Seqs : Array[1..254] Of Byte = (
        // TuneMelodyAt: the betting tune, a carnival waltz in C major. A
        // soft pulse wave, eight bars of three quarter notes, then it
        // loops.
        99, 3, 97, 64, 100, 0, 8, 98, 8, 86,
        55, 4, 60, 4, 64, 4,                    // G4 C5 E5
        67, 8, 64, 4,                           // G5 E5
        65, 4, 62, 4, 59, 4,                    // F5 D5 B4
        55, 8, 96, 4,                           // G4, rest
        57, 4, 60, 4, 65, 4,                    // A4 C5 F5
        64, 4, 67, 4, 64, 4,                    // E5 G5 E5
        62, 4, 65, 2, 64, 2, 62, 4,             // D5 F5 E5 D5
        60, 8, 96, 4,                           // C5, rest
        101,
        // TuneBassAt: a triangle wave, oom-pah-pah, the chord's root,
        // third and fifth
        99, 3, 97, 16, 98, 6, 132,
        36, 4, 40, 4, 43, 4,                    // C3 E3 G3
        36, 4, 40, 4, 43, 4,                    // C3 E3 G3
        31, 4, 35, 4, 38, 4,                    // G2 B2 D3
        31, 4, 35, 4, 38, 4,                    // G2 B2 D3
        29, 4, 33, 4, 36, 4,                    // F2 A2 C3
        36, 4, 40, 4, 43, 4,                    // C3 E3 G3
        31, 4, 35, 4, 38, 4,                    // G2 B2 D3
        36, 8, 96, 4,                           // C3, rest
        101,

        // WinMelodyAt: a roll won, a rising arpeggio on a square wave,
        // over C major (WinBassAt)
        99, 3, 97, 64, 100, 0, 8, 98, 9, 168,
        60, 2, 64, 2, 67, 4,                    // C5 E5 G5
        102,
        99, 3, 97, 16, 98, 9, 136,
        36, 4, 43, 4,                           // C3 G3
        102,

        // BigWinMelodyAt: a big win, more than the stakes again. The
        // arpeggio climbs higher and comes back to the top (BigWinBassAt).
        99, 3, 97, 64, 100, 0, 8, 98, 9, 168,
        60, 2, 64, 2, 67, 2, 72, 4,             // C5 E5 G5 C6
        67, 2, 72, 2, 76, 8,                    // G5 C6 E6
        102,
        99, 3, 97, 16, 98, 9, 136,
        36, 6, 43, 6, 48, 10,                   // C3 G3 C4
        102,

        // TripleMelodyAt: a triple, a bugle call on a narrow pulse, over
        // a marching bass (TripleBassAt)
        99, 3, 97, 64, 100, 0, 6, 98, 9, 184,
        55, 2, 55, 2, 55, 2, 60, 6,             // G4 G4 G4 C5
        55, 2, 60, 2, 64, 2, 67, 8,             // G4 C5 E5 G5
        64, 2, 67, 12,                          // E5 G5
        102,
        99, 3, 97, 16, 98, 9, 152,
        36, 8, 31, 8, 36, 8, 43, 4, 48, 12,     // C3 G2 C3 G3 C4
        102,

        // BrokeMelodyAt: broke, a sawtooth falling a semitone at a time,
        // with a vibrato that makes it "wah", then a low note
        // (BrokeBassAt)
        99, 3, 97, 32, 98, 32, 200,
        55, 8, 54, 8, 53, 8, 52, 20,            // G4 F#4 F4 E4
        102,
        99, 3, 97, 32, 98, 0, 250,
        96, 24, 28, 20,                         // rest, E2
        102);

// Waits for the raster to go back to the top of the screen, so sounds
// started next all start between two interrupts and stay together.
Procedure WaitFrame;
Begin
    While (Peek(VicCtrl1) & 128) = 0 Do Begin End;
    While (Peek(VicCtrl1) & 128) <> 0 Do Begin End;
End;

// Sets the waveform, pulse width and envelope of voice and its twin.
// Each effect sets them up first, since they share the voices.
Procedure SetUpVoices(voice : Byte; wave, width : Word; attack, decay,
    sustain, release : Byte);
Var
    v, i : Byte;
Begin
    v := voice;
    For i := 1 To 2 Do Begin
        SetWaveform(v, wave);
        SetPulseWidth(v, width);
        SetEnvelope(v, attack, decay, sustain, release);
        v := v + LeftStep;
    End;
End;

// Plays a note on voice and its twin.
Procedure PlayBoth(voice : Byte; note : Word; frames : Byte);
Begin
    PlayNote(voice, note, frames);
    PlayNote(voice + LeftStep, note, frames);
End;

// Starts two sequences together, mel on the melody voices and bas on
// the bass voices. The sequences set their own waveforms and envelopes.
Procedure PlayPairs(mel, bas : ^Byte);
Var
    v : Byte;
Begin
    WaitFrame;
    v := MelodyVoice;
    While v <= MelodyVoice + LeftStep Do Begin
        PlaySequence(v, mel);
        PlaySequence(v + 1, bas);
        v := v + LeftStep;
    End;
End;

// Stops every voice, with its effects, and the tune waiting to start.
// An effect stopped with the music is only cut short.
Procedure StopTune;
Begin
    TunePending := False;
    StopAll;
End;

// Returns True while a music or effects voice plays. A voice and its
// twin always start together, so the right's tell for both.
Function Busy : Boolean;
Begin
    Busy := IsPlaying(MelodyVoice) Or IsPlaying(BassVoice) Or
        IsPlaying(FxVoice);
End;

// Starts the tune once the roll's sounds have ended, if the music is
// on. WaitKey starts it, so the player can bet meanwhile.
Procedure TuneLater;
Begin
    TunePending := MusicOn;
End;

// Turns the music on or off. Turned on, the tune starts once nothing
// else plays; turned off, it stops at once.
Procedure ToggleMusic;
Begin
    MusicOn := Not MusicOn;
    If MusicOn Then TuneLater Else StopTune;
End;

// Starts the tune from the top if it is waiting and nothing plays.
// Stopping the voices first ends the broke jingle's vibrato.
Procedure CheckTune;
Begin
    If TunePending And (Not Busy) Then Begin
        StopTune;
        PlayPairs(@Seqs[TuneMelodyAt], @Seqs[TuneBassAt]);
    End;
End;

// A chip placed: a short, high triangle click.
Procedure SfxChip;
Begin
    SetUpVoices(FxVoice, WaveTriangle, 0, 0, 2, 0, 2);
    PlayBoth(FxVoice, 7 * 12 + NoteC, 2);
End;

// A key that can't be honored: a low square buzz.
Procedure SfxBuzz;
Begin
    SetUpVoices(FxVoice, WavePulse, 2048, 0, 4, 10, 4);
    PlayBoth(FxVoice, 2 * 12 + NoteA, 12);
End;

// Readies the voices for the tumble: the music stops, the effects
// voices rattle with noise and the bass voices thud with it.
Procedure TumbleBegin;
Begin
    StopTune;
    SetUpVoices(FxVoice, WaveNoise, 0, 0, 3, 0, 2);
    SetUpVoices(BassVoice, WaveNoise, 0, 0, 9, 0, 8);
End;

// A die changed face as it tumbles: a short burst of noise.
Procedure SfxRattle;
Begin
    PlayBoth(FxVoice, 6 * 12 + NoteC, 1);
End;

// A die landed: a low noise thud.
Procedure SfxLand;
Begin
    PlayBoth(BassVoice, 2 * 12 + NoteC, 4);
End;

// Waits for the last die's thud, so the sound after it doesn't cut it.
Procedure WaitThud;
Begin
    While IsPlaying(BassVoice) Do Begin End;
End;

// A roll lost: a low sawtooth that falls.
Procedure SfxLost;
Var
    v : Byte;
Begin
    WaitThud;
    SetUpVoices(FxVoice, WaveSaw, 0, 0, 8, 0, 8);
    v := FxVoice;
    While v <= FxVoice + LeftStep Do Begin
        PlayFreq(v, 3000, 12);
        Sweep(v, 3000, 600, 18);
        v := v + LeftStep;
    End;
End;

// The jingles play on the music voices, with the music on or off.
Procedure JingleWon(big : Boolean);
Begin
    WaitThud;
    If big Then PlayPairs(@Seqs[BigWinMelodyAt], @Seqs[BigWinBassAt])
    Else PlayPairs(@Seqs[WinMelodyAt], @Seqs[WinBassAt]);
End;

Procedure JingleTriple;
Begin
    WaitThud;
    PlayPairs(@Seqs[TripleMelodyAt], @Seqs[TripleBassAt]);
End;

// The vibrato is set before the sequence starts. It stays on from
// note to note, and each note starts it over. The tune's start stops
// the voices, which ends it.
Procedure JingleBroke;
Begin
    WaitThud;
    Vibrato(MelodyVoice, BrokeVibratoDepth, BrokeVibratoFrames);
    Vibrato(MelodyVoice + LeftStep, BrokeVibratoDepth,
        BrokeVibratoFrames);
    PlayPairs(@Seqs[BrokeMelodyAt], @Seqs[BrokeBassAt]);
End;

// Waits for a key. While the tune waits to start the key is read
// without waiting, so CheckTune can start it.
Function WaitKey : Char;
Var
    ch : Char;
Begin
    ch := Chr(0);
    While TunePending And (ch = Chr(0)) Do Begin
        ch := GetKeyNoWait;
        CheckTune;
    End;
    If ch = Chr(0) Then ch := GetKey;
    WaitKey := ch;
End;

End.
