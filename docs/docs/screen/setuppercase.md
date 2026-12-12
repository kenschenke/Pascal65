# SetUpperCase

Sets the character set to upper case.

## Declaration

    Uses Screen;

    Procedure SetUpperCase;

## Description

*SetUpperCase* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure switches the font in use to its upper case half. The font itself doesn't change, so
a font selected with BASIC's *FONT* command stays. When the program ends, the case it started with
is put back.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    SetUpperCase;
End.
```
