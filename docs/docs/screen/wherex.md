# WhereX

Returns the cursor's column.

## Declaration

    Uses Screen;

    Function WhereX : Byte;

## Description

*WhereX* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This function returns the cursor's column, 1-based on the whole screen, not the window.

## Example ##

```
Program example;

Uses Screen;

Var
    col : Byte;

Begin
    ClearScreen;
    Write('Hello');
    col := WhereX;  // 6
End.
```
