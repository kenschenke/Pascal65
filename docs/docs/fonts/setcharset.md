# SetCharset

Shows the charset at an address.

## Declaration

    Uses Fonts;

    Procedure SetCharset(address : Cardinal);

## Description

*SetCharset* is a part of the Fonts library.  You must reference the Fonts library in a *Uses*
statement.

This procedure makes the screen draw its characters from the charset at *address*: a font in RAM,
such as one at *FontArea*, a ROM font's address or *InternalFont*, the KERNAL's own. The address can
be any byte the VIC-IV can read, in the MEGA65's first 384K. The Screen library's *SetLowerCase* shows
the 256 characters 2048 bytes after it.

When the program ends, the charset it started with is put back.

## Example ##

```
Program example;

Uses Fonts;

Begin
    CopyRomCharset(FontArea);
    SetCharset(FontArea);
    // ... change characters with DefineChar ...
    SetCharset(InternalFont);
End.
```
