# CursorOn

Shows the cursor.

## Declaration

    Uses Screen;

    Procedure CursorOn;

## Description

*CursorOn* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure makes the cursor flash at its position, as it does while BASIC waits for a key. It
stays on, and follows *GotoXY*, *Write* and the drawing routines, until *CursorOff* or the end of the
program.

The cursor is off when a program starts.

## Example ##

```
Program example;

Uses Screen;

Var
    ch : Char;

Begin
    ClearScreen;
    Write('Press a key ');
    CursorOn;
    ch := GetKey;
    CursorOff;
End.
```
