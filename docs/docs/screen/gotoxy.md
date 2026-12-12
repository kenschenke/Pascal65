# GotoXY

Moves the cursor.

## Declaration

    Uses Screen;

    Procedure GotoXY(col, row : Byte);

## Description

*GotoXY* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure moves the cursor to column *col* and row *row*, 1-based on the whole screen. The cursor
is the KERNAL's, so *Write* and *Writeln* write where it is.

A cell outside the current window (see *Window*) doesn't move the cursor.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    GotoXY(10, 5);
    Write('Hello');
End.
```
