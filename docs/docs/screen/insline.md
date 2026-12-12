# InsLine

Inserts a line.

## Declaration

    Uses Screen;

    Procedure InsLine;

## Description

*InsLine* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure inserts a blank line at the cursor's row, in the current text color. The rows below it,
to the bottom of the window, move down one and the window's last row is lost.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    Writeln('Line 2');
    GotoXY(1, 1);
    InsLine;
    Write('Line 1');
End.
```
