# FillRect

Fills a rectangle with a character.

## Declaration

    Uses ScreenBlocks;

    Procedure FillRect(col, row, width, height : Byte; ch : Char);

## Description

*FillRect* is a part of the ScreenBlocks library.  You must reference the ScreenBlocks library in a
*Uses* statement.

This procedure writes the character *ch* (PETSCII, as *Write* takes it) to every cell of the rectangle
whose top left is column *col*, row *row* (1-based), *width* columns wide and *height* rows high. The
cells' colors are left as they are: use *ColorRect* to color them.

Only the part of the rectangle inside the window is written. A *width* or *height* of 0 writes nothing.

## Example ##

```
Program example;

Uses Screen, ScreenBlocks;

Begin
    ClearScreen;
    FillRect(10, 5, 20, 3, '*');
    ColorRect(10, 5, 20, 3, 7);
End.
```
