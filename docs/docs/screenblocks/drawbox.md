# DrawBox

Draws a box.

## Declaration

    Uses ScreenBlocks;

    Procedure DrawBox(col, row, width, height, color : Byte);

## Description

*DrawBox* is a part of the ScreenBlocks library.  You must reference the ScreenBlocks library in a
*Uses* statement.

This procedure draws the edges of the rectangle whose top left is column *col*, row *row* (1-based),
*width* columns wide and *height* rows high, with the PETSCII corner and line characters, which look
the same in upper and lower case. The cells inside are left alone. The color is 0 through 15, or 16
through 31 for the same colors in bold, as Screen's *SetTextColor* takes it, and each cell keeps its
blink, reverse and underline attributes.

A box narrower or shorter than 2 draws nothing. Only the part of the box inside the window is drawn.

## Example ##

```
Program example;

Uses Screen, ScreenBlocks;

Begin
    ClearScreen;
    DrawBox(10, 5, 22, 5, 14);
    DrawText(12, 7, 'Inside the box');
End.
```
