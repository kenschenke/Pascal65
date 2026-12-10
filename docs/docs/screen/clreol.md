# ClrEol

Clears to the end of the line.

## Declaration

    Uses Screen;

    Procedure ClrEol;

## Description

*ClrEol* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure clears from the cursor to the right edge of the window, in the current text color.
The cursor doesn't move.

## Example ##

```
Program example;

Uses Screen;

Begin
    GotoXY(1, 1);
    ClrEol;
    Write('Status: OK');
End.
```
