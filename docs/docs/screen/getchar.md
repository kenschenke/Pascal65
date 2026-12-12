# GetChar

Reads a character from the screen.

## Declaration

    Uses Screen;

    Function GetChar(col, row : Byte) : Char;

## Description

*GetChar* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This function returns the character at column *col* and row *row* (1-based) as PETSCII: the character
that *DrawChar* would draw there. A reversed character reads as the character itself. Use *GetCharRaw*
for the screen code.

Any cell on the screen can be read, inside the window or not. A cell off the screen, at a *col* or *row*
of 0 or past the last column or row, reads as *Chr(0)*.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    DrawText(1, 1, 'abc');
    If GetChar(2, 1) = 'b' Then Writeln('Found it');
End.
```
