# GetColor

Reads a color from the screen.

## Declaration

    Uses Screen;

    Function GetColor(col, row : Byte) : Byte;

## Description

*GetColor* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This function returns the color of the cell at column *col* and row *row* (1-based), 0 through 31 as
*SetTextColor* takes it: colors 16 through 31 are bold. The other attributes (see *SetAttributes*)
aren't included.

Any cell on the screen can be read, inside the window or not. A cell off the screen, at a *col* or *row*
of 0 or past the last column or row, reads as 0.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    SetTextColor(5);
    DrawText(1, 1, 'Hi');
    If GetColor(1, 1) = 5 Then Writeln('Green');
End.
```
