# WhereY

Returns the cursor's row.

## Declaration

    Uses Screen;

    Function WhereY : Byte;

## Description

*WhereY* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This function returns the cursor's row, 1-based on the whole screen, not the window.

## Example ##

```
Program example;

Uses Screen;

Var
    row : Byte;

Begin
    ClearScreen;
    Writeln('Hello');
    row := WhereY;  // 2
End.
```
