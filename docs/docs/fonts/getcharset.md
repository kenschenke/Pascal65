# GetCharset

Returns the address of the charset in use.

## Declaration

    Uses Fonts;

    Function GetCharset : Cardinal;

## Description

*GetCharset* is a part of the Fonts library.  You must reference the Fonts library in a *Uses*
statement.

This function returns the address the screen draws its characters from, as *SetCharset* and
*SelectRomFont* set it. The KERNAL's own font is *InternalFont* ($1000) in upper case and $1800 in
lower case: the Screen library's *SetLowerCase* adds 2048 to the address, whatever charset is in use.

## Example ##

```
Program example;

Uses Fonts;

Var
    old : Cardinal;

Begin
    old := GetCharset;
    SelectRomFont(RomFontB);
    // ...
    SetCharset(old);
End.
```
