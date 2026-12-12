(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * Fonts Library: character sets in RAM and the ROM fonts
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit Fonts;

Interface

Type
    // A character's eight rows of pixels, the top row first
    CharBitmap = Array[0..7] Of Byte;

Const
    // Free memory for fonts: 4096 bytes from FontArea, a 512-character
    // set, or two 256-character sets at FontArea and FontArea2
    FontArea = $1E700;
    FontArea2 = $1EF00;
    // The KERNAL's own font
    InternalFont = $1000;
    // The ROM fonts, for SelectRomFont
    RomFontA = 0;
    RomFontB = 1;
    RomFontC = 2;

Procedure SetCharset(address : Cardinal);
Function GetCharset : Cardinal;
Procedure CopyRomCharset(address : Cardinal);
Procedure DefineChar(code : Word; Var bitmap : CharBitmap);
Function LoadCharset(filename : String) : Boolean;
Procedure SelectRomFont(font : Byte);

Implementation Library

End.
