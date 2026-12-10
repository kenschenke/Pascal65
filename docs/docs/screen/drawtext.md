# DrawText

Draws a text string on the screen.

## Declaration

    Uses Screen;

    Procedure DrawText(col, row : Byte; text : String);

## Description

*DrawText* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure draws a text string on the screen in the current text color. The *col* and *row* parameters
are 1-based.  The string is PETSCII characters.  Use *DrawTextRaw* to draw with screen codes instead.

Only the part on the screen is drawn. A *row* of 0 or past the last row draws nothing, column 0 is
just left of the screen, and the text stops at the right edge rather than wrapping to the next row.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    SetTextColor(2);
    DrawText(5, 5, 'Hello');
End.
```
