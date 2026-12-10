# CursorOff

Hides the cursor.

## Declaration

    Uses Screen;

    Procedure CursorOff;

## Description

*CursorOff* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure stops the cursor flashing and puts back the character under it. The library also
turns the cursor off when the program ends.

## Example ##

```
Program example;

Uses Screen;

Begin
    CursorOn;
    Write('Working...');
    CursorOff;
End.
```
