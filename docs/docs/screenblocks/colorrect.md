# ColorRect

Colors a rectangle.

## Declaration

    Uses ScreenBlocks;

    Procedure ColorRect(col, row, width, height, color : Byte);

## Description

*ColorRect* is a part of the ScreenBlocks library.  You must reference the ScreenBlocks library in a
*Uses* statement.

This procedure gives every cell of the rectangle whose top left is column *col*, row *row* (1-based),
*width* columns wide and *height* rows high the color *color*, without changing its character. The
color is 0 through 15, or 16 through 31 for the same colors in bold, as Screen's *SetTextColor* takes
it; a color over 31 is taken modulo 32. Each cell keeps its blink, reverse and underline attributes.

Only the part of the rectangle inside the window is colored.

## Example ##

```
Program example;

Uses Screen, ScreenBlocks;

Begin
    ClearScreen;
    DrawText(1, 1, 'Hello, world');
    ColorRect(1, 1, 5, 1, 2);    // Hello in red
    ColorRect(8, 1, 5, 1, 21);   // world in bold green
End.
```
