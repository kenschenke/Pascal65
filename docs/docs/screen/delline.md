# DelLine

Deletes a line.

## Declaration

    Uses Screen;

    Procedure DelLine;

## Description

*DelLine* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure deletes the cursor's row. The rows below it, to the bottom of the window, move up one,
and the window's last row is cleared in the current text color.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    Writeln('Line 1');
    Writeln('Line 2');
    GotoXY(1, 1);
    DelLine;  // Line 2 is now on row 1
End.
```
