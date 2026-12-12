# GetCharRaw

Reads a screen code from the screen.

## Declaration

    Uses Screen;

    Function GetCharRaw(col, row : Byte) : Byte;

## Description

*GetCharRaw* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This function returns the screen code at column *col* and row *row* (1-based), as it is, with bit 7 set
for a reversed character. Use *GetChar* for PETSCII.

Any cell on the screen can be read, inside the window or not. A cell off the screen, at a *col* or *row*
of 0 or past the last column or row, reads as 0.

## Example ##

```
Program example;

Uses Screen;

Var
    code : Byte;

Begin
    ClearScreen;
    DrawTextRaw(1, 1, Chr(1));
    code := GetCharRaw(1, 1);  // 1
End.
```
