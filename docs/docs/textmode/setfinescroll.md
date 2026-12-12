# SetFineScroll

Moves the text a pixel at a time.

## Declaration

    Uses TextMode;

    Procedure SetFineScroll(x, y : Byte);

## Description

*SetFineScroll* is a part of the TextMode library.  You must reference the TextMode library in a
*Uses* statement.

This procedure moves the characters *x* pixels to the right and *y* pixels down from where the size
puts them, any number from 0 to 255. The border covers what moves past it. *SetFineScroll(0, 0)*
puts the characters back.

To scroll smoothly, move the text a pixel at a time, from 0 to 7, then move the characters a whole
cell with the ScreenBlocks library's *ScrollRect* and start again at 0. The Screen library's
*WaitVBlank* waits for the right moment to do either.

*SetTextSize* puts the scroll back to 0, as does the end of the program.

## Example ##

```
Program example;

Uses Screen, TextMode;

Var
    x : Byte;

Begin
    DrawText(1, 1, 'sliding');
    For x := 0 To 7 Do Begin
        WaitVBlank;
        SetFineScroll(x, 0);
    End;
End.
```
