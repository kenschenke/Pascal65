# DefineChar

Changes a character of the charset in use.

## Declaration

    Uses Fonts;

    Type CharBitmap = Array[0..7] Of Byte;

    Procedure DefineChar(code : Word; Var bitmap : CharBitmap);

## Description

*DefineChar* is a part of the Fonts library.  You must reference the Fonts library in a *Uses*
statement.

This procedure writes the eight bytes of *bitmap*, the character's rows of pixels from the top, to
character *code* of the charset in use, which must be in RAM (see *SetCharset*). In each byte the
high bit is the leftmost pixel. *code* is a screen code, 0 through 255 for the upper case set and 256
through 511 for the lower case set.

It does nothing for a code over 511, while the KERNAL's font or a ROM font is in use, or if the
character would be past the free memory for fonts ($1F6FF): at *FontArea2*, codes 0 through 255.

*bitmap* must be a variable of type *CharBitmap*. To define characters from a table, an array of
*CharBitmap*, copy each element to a variable first.

## Example ##

```
Program example;

Uses Fonts;

Var
    smiley : CharBitmap = ($3C, $42, $A5, $81, $A5, $99, $42, $3C);

Begin
    CopyRomCharset(FontArea);
    SetCharset(FontArea);
    DefineChar(0, smiley);      // The @ sign
    Writeln('@');
End.
```
