Program FontsTest;

// Tests the Fonts library by reading back the VIC-IV's charset pointer
// (CHARPTR, $D068-$D06A) and the memory the routines write. Fonts may be
// written only to RAM, and in bank 1 not past $1F6FF (the reserved page
// at $1F700): each check that nothing was written compares a byte with
// what it held before. The program ends with a ROM font selected, and
// fontsclean, run next, checks that cleanup put the KERNAL's back.
//
// The letters are lower case in the source, which petcat makes PETSCII.

Uses Screen, Fonts;

Const
    CharPtr = $D068;
    RomA = $29000;
    RomB = $3D000;
    RomC = $2D000;
    Reserved = $1F700;

Type
    Glyph = Record
        code : Word;
        bm : CharBitmap;
    End;

Var
    anyErrors : Boolean;
    errList : String;
    start : Cardinal;
    smiley : CharBitmap = ($3C, $42, $A5, $81, $A5, $99, $42, $3C);
    blank : CharBitmap = ($0F, $1E, $2D, $3C, $4B, $5A, $69, $78);
    glyphs : Array[1..3] Of CharBitmap;
    gl : Glyph;

// Records an error. Nothing is printed until the end.
Procedure Error(num : Integer);
Begin
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

Procedure ReportFailure;
Var
    f : Text;
    acc : String;
Begin
    // Keep entries from earlier tests
    acc := '';
    Assign(f, 'testfailed');
    Reset(f);
    If IOResult = 0 Then Readln(f, acc);
    Close(f);
    If Length(acc) < 150 Then acc := acc + 'fontstest:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Function ReadPtr : Cardinal;
Begin
    ReadPtr := PeekL(CharPtr) & $FFFFFF;
End;

// The charset pointer must be ptr, read both ways
Procedure ExpectPtr(ptr : Cardinal; num : Integer);
Begin
    If ReadPtr <> ptr Then Error(num);
    If GetCharset <> ptr Then Error(num + 1);
End;

// Fills count bytes from addr with val
Procedure Fill(addr : Cardinal; count : Word; val : Byte);
Var
    n : Word;
Begin
    For n := 1 To count Do Poke(addr + n - 1, val);
End;

// The count bytes from addr must be the same as those from src
Procedure ExpectSame(addr, src : Cardinal; count : Word; num : Integer);
Var
    n : Word;
    bad : Boolean;
Begin
    bad := false;
    For n := 0 To count - 1 Do
        If Peek(addr + n) <> Peek(src + n) Then bad := true;
    If bad Then Error(num);
End;

// The 8 bytes of character code at base must be bm's
Procedure ExpectChar(base : Cardinal; code : Word; Var bm : CharBitmap;
    num : Integer);
Var
    n : Byte;
Begin
    For n := 0 To 7 Do
        If Peek(base + code * 8 + n) <> bm[n] Then Error(num);
End;

// A byte of a font file: the files written below hold this pattern
Function Pattern(n : Word) : Byte;
Begin
    Pattern := Byte(n * 7 + 3);
End;

// Writes count bytes of the pattern to a file
Procedure WriteFont(name : String; count : Word);
Var
    f : File Of Byte;
    b : Byte;
    n : Word;
Begin
    Assign(f, name);
    Rewrite(f);
    For n := 0 To count - 1 Do Begin
        b := Pattern(n);
        Write(f, b);
    End;
    Close(f);
End;

// The count bytes from addr must be the pattern
Procedure ExpectPattern(addr : Cardinal; count : Word; num : Integer);
Var
    n : Word;
    bad : Boolean;
Begin
    bad := false;
    For n := 0 To count - 1 Do
        If Peek(addr + n) <> Pattern(n) Then bad := true;
    If bad Then Error(num);
End;

Procedure PointerTests;
Begin
    SetCharset(FontArea);
    ExpectPtr($1E700, 10);
    If (Peek(CharPtr) <> 0) Or (Peek(CharPtr + 1) <> $E7) Or
        (Peek(CharPtr + 2) <> 1) Then Error(12);
    SetCharset(FontArea2);
    ExpectPtr($1EF00, 13);
    SetCharset($12345);
    ExpectPtr($12345, 15);
    SetCharset(InternalFont);
    ExpectPtr($1000, 17);

    // Screen's case switch is CHARPTR bit 11, whatever the charset
    SetCharset(FontArea);
    SetLowerCase;
    ExpectPtr(FontArea2, 19);
    SetUpperCase;
    ExpectPtr(FontArea, 21);

    // The ROM fonts, in the case the screen shows
    SelectRomFont(RomFontA);
    ExpectPtr(RomA, 23);
    SelectRomFont(RomFontB);
    ExpectPtr(RomB, 25);
    SelectRomFont(RomFontC);
    ExpectPtr(RomC, 27);
    SetLowerCase;
    ExpectPtr(RomC + $800, 29);
    SelectRomFont(RomFontB);
    ExpectPtr(RomB + $800, 31);
    SetUpperCase;
    ExpectPtr(RomB, 33);
    // Not a ROM font: nothing changes
    SelectRomFont(3);
    ExpectPtr(RomB, 35);
    SelectRomFont(255);
    ExpectPtr(RomB, 37);
End;

Procedure CopyTests;
Var
    b0, b1 : Byte;
Begin
    // C until a ROM font is selected, both cases
    SelectRomFont(RomFontC);
    Fill(FontArea, 4096, $55);
    CopyRomCharset(FontArea);
    ExpectSame(FontArea, RomC, 4096, 40);
    // The font selected last
    SelectRomFont(RomFontA);
    Fill(FontArea, 4096, $55);
    CopyRomCharset(FontArea);
    ExpectSame(FontArea, RomA, 4096, 41);
    SelectRomFont(RomFontB);
    Fill(FontArea, 4096, $55);
    CopyRomCharset(FontArea);
    ExpectSame(FontArea, RomB, 4096, 42);
    // The copy doesn't change the charset in use
    ExpectPtr(RomB, 43);

    // FontArea2 has room for 2048 bytes before the reserved page
    b0 := Peek(Reserved);
    Fill(FontArea2, 2048, $55);
    CopyRomCharset(FontArea2);
    ExpectSame(FontArea2, RomB, 2048, 45);
    If Peek(Reserved) <> b0 Then Error(46);
    // Eight bytes before it: one character
    SelectRomFont(RomFontA);
    Fill(Reserved - 8, 8, $55);
    CopyRomCharset(Reserved - 8);
    ExpectSame(Reserved - 8, RomA, 8, 47);
    If Peek(Reserved) <> b0 Then Error(48);
    // At it: nothing
    CopyRomCharset(Reserved);
    If Peek(Reserved) <> b0 Then Error(49);

    // Not RAM: the ROM and below $2000
    b0 := Peek(RomC + 8);
    b1 := Peek($1F00);
    CopyRomCharset(RomC);
    CopyRomCharset($1F00);
    If Peek(RomC + 8) <> b0 Then Error(50);
    If Peek($1F00) <> b1 Then Error(51);
End;

Procedure DefineTests;
Var
    b0, b1 : Byte;
    code : Word;
Begin
    // A 512-character set at FontArea: codes 0 to 511
    Fill(FontArea, 4096, 0);
    SetCharset(FontArea);
    DefineChar(0, smiley);
    ExpectChar(FontArea, 0, smiley, 60);
    DefineChar(255, blank);
    ExpectChar(FontArea, 255, blank, 61);
    DefineChar(256, smiley);
    ExpectChar(FontArea, 256, smiley, 62);
    DefineChar(511, blank);
    ExpectChar(FontArea, 511, blank, 63);
    // A character between others: they are left alone
    DefineChar(65, smiley);
    ExpectChar(FontArea, 65, smiley, 64);
    If (Peek(FontArea + 64 * 8 + 7) <> 0) Or
        (Peek(FontArea + 66 * 8) <> 0) Then Error(65);
    // An element of an array of CharBitmap and a record's field
    glyphs[1] := smiley;
    glyphs[2] := blank;
    glyphs[3] := smiley;
    DefineChar(65, glyphs[2]);
    ExpectChar(FontArea, 65, blank, 73);
    gl.code := 66;
    gl.bm := blank;
    DefineChar(gl.code, gl.bm);
    ExpectChar(FontArea, 66, blank, 74);
    // Over 511: nothing
    b0 := Peek(Reserved);
    DefineChar(512, smiley);
    DefineChar(1000, smiley);
    DefineChar($FFFF, smiley);
    If Peek(Reserved) <> b0 Then Error(66);

    // A 256-character set at FontArea2: 256 is past the free memory
    SetCharset(FontArea2);
    DefineChar(255, smiley);
    ExpectChar(FontArea2, 255, smiley, 67);
    DefineChar(256, blank);
    If Peek(Reserved) <> b0 Then Error(68);
    // Lower case is the second half of the set at FontArea
    SetCharset(FontArea);
    SetLowerCase;
    DefineChar(1, blank);
    ExpectChar(FontArea2, 1, blank, 69);
    SetUpperCase;

    // Not RAM: the ROM and the KERNAL's font do nothing
    SelectRomFont(RomFontC);
    b0 := Peek(RomC + 8);
    DefineChar(1, blank);
    If Peek(RomC + 8) <> b0 Then Error(70);
    SetCharset(InternalFont);
    b1 := Peek($1008);
    DefineChar(1, blank);
    If Peek($1008) <> b1 Then Error(71);
    // Every code through the RAM charset
    SetCharset(FontArea);
    For code := 0 To 511 Do DefineChar(code, smiley);
    ExpectSame(FontArea + 8, FontArea, 4088, 72);
End;

Procedure LoadTests;
Var
    b0 : Byte;
Begin
    WriteFont('fontfile', 2048);
    WriteFont('fontshort,p', 16);
    WriteFont('fontbig', 2049);

    // A SEQ file of 2048 bytes
    SetCharset(FontArea);
    Fill(FontArea, 2064, 0);
    If Not LoadCharset('fontfile') Then Error(80);
    ExpectPattern(FontArea, 2048, 81);
    If Peek(FontArea + 2048) <> 0 Then Error(82);
    // A PRG file, short: its bytes, and the rest left alone
    Fill(FontArea, 32, 0);
    If Not LoadCharset('fontshort') Then Error(83);
    ExpectPattern(FontArea, 16, 84);
    If Peek(FontArea + 16) <> 0 Then Error(85);
    // FontArea2 has room for 2048 bytes: all of fontfile, not fontbig
    b0 := Peek(Reserved);
    SetCharset(FontArea2);
    Fill(FontArea2, 2048, 0);
    If Not LoadCharset('fontfile') Then Error(86);
    ExpectPattern(FontArea2, 2048, 87);
    If LoadCharset('fontbig') Then Error(88);
    If Peek(Reserved) <> b0 Then Error(89);

    // A missing file loads nothing
    SetCharset(FontArea);
    Fill(FontArea, 8, $AA);
    If LoadCharset('nosuchfont') Then Error(90);
    If Peek(FontArea) <> $AA Then Error(91);
    // Nor does an empty name, or a charset that isn't RAM
    If LoadCharset('') Then Error(92);
    SetCharset(InternalFont);
    If LoadCharset('fontfile') Then Error(93);
    SelectRomFont(RomFontC);
    b0 := Peek(RomC);
    If LoadCharset('fontfile') Then Error(94);
    If Peek(RomC) <> b0 Then Error(95);
    // The charset in use is unchanged
    ExpectPtr(RomC, 96);
End;

Begin
    Writeln('Running fonts tests');

    anyErrors := false;
    errList := '';

    start := ReadPtr;
    If (start & $FFF7FF) <> $1000 Then Error(1)
    Else Begin
        ExpectPtr(start, 2);
        PointerTests;
        CopyTests;
        DefineTests;
        LoadTests;
    End;

    // Ends on a ROM font: fontsclean checks cleanup put the KERNAL's back
    SetUpperCase;
    SelectRomFont(RomFontB);
    If anyErrors Then Begin
        Writeln('FontsTest failed:', errList);
        ReportFailure;
    End;
End.
