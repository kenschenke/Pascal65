# SelectRomFont

Shows one of the ROM fonts.

## Declaration

    Uses Fonts;

    Procedure SelectRomFont(font : Byte);

## Description

*SelectRomFont* is a part of the Fonts library.  You must reference the Fonts library in a *Uses*
statement.

This procedure shows the ROM font *font*, in the case the screen shows: *RomFontA* (the C64's set,
with ASCII lower case), *RomFontB* (a terminal style set) or *RomFontC* (the C64's PETSCII set, whose
characters are the KERNAL's). Any other number does nothing.

The font selected last is also the one *CopyRomCharset* copies.

When the program ends, the charset it started with is put back.

## Example ##

```
Program example;

Uses Fonts;

Begin
    SelectRomFont(RomFontB);
    Writeln('a terminal style font');
End.
```
