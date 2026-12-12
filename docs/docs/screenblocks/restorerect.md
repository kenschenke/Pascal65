# RestoreRect

Restores a rectangle saved by *SaveRect*.

## Declaration

    Uses ScreenBlocks;

    Procedure RestoreRect(handle : Word);

## Description

*RestoreRect* is a part of the ScreenBlocks library.  You must reference the ScreenBlocks library in a
*Uses* statement.

This procedure writes the characters and colors that *SaveRect* saved back at the column and row they
came from, and frees the memory they took. The *handle* is the one *SaveRect* returned, and can't be
used again afterwards. A *handle* of 0 does nothing.

Only the part inside the window is written. The screen's size isn't saved: after a change from 80 to 40
columns, say, the rectangle goes back at the same column and row, and the part off the new screen is
left out.

## Example ##

```
Program example;

Uses Screen, ScreenBlocks;

Var
    saved : Word;
    ch : Char;

Begin
    Writeln('The text under the popup');
    saved := SaveRect(5, 1, 30, 5);
    FillRect(5, 1, 30, 5, ' ');
    DrawBox(5, 1, 30, 5, 7);
    DrawText(7, 3, 'Press a key');
    ch := GetKey;
    RestoreRect(saved);
End.
```
