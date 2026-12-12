# CopyRomCharset

Copies a ROM font to RAM.

## Declaration

    Uses Fonts;

    Procedure CopyRomCharset(address : Cardinal);

## Description

*CopyRomCharset* is a part of the Fonts library.  You must reference the Fonts library in a *Uses*
statement.

This procedure copies the ROM font selected last with *SelectRomFont*, or *RomFontC* if none has
been, to *address*: all 512 characters, 4096 bytes, upper and lower case. It doesn't change the
charset in use: show the copy with *SetCharset*.

The copy stops where the free memory for fonts ends, at $1F6FF, so at *FontArea2* it copies the
first 2048 bytes, the upper case set. An address that isn't RAM (below $2000, the ROM at $20000 to
$3FFFF, or past $5FFFF) copies nothing.

## Example ##

```
Program example;

Uses Fonts;

Begin
    SelectRomFont(RomFontA);
    CopyRomCharset(FontArea);
    SetCharset(FontArea);
End.
```
