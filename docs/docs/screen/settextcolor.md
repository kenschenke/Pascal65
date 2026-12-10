# SetTextColor

Sets the current text color.

## Declaration

    Uses Screen;

    Procedure SetTextColor(color : Byte);

## Description

*SetTextColor* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure sets the current text color using the standard Commodore colors 0 through 15. Future calls to
*DrawChar*, *DrawCharRaw*, *DrawText*, and *DrawTextRaw* will use the new text color, and so will
*ClearScreen*, *ClrEol*, *InsLine* and *DelLine* and, after one of those, *Write*.

Colors 16 through 31 are colors 0 through 15 in bold, as the BASIC editor's ESC S makes them. A color
of 32 or more is taken modulo 32. *SetAttributes* adds blink, reverse and underline.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    SetTextColor(0);
End.
```
