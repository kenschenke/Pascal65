# ScrollRect

Scrolls a rectangle by one cell.

## Declaration

    Uses ScreenBlocks;

    Const
        ScrollUp = 0;
        ScrollDown = 1;
        ScrollLeft = 2;
        ScrollRight = 3;

    Procedure ScrollRect(col, row, width, height, direction : Byte);

## Description

*ScrollRect* is a part of the ScreenBlocks library.  You must reference the ScreenBlocks library in a
*Uses* statement.

This procedure moves the cells of the rectangle whose top left is column *col*, row *row* (1-based),
*width* columns wide and *height* rows high one cell in the *direction* given: *ScrollUp*,
*ScrollDown*, *ScrollLeft* or *ScrollRight*. Each cell's character and color move together. The row
or column that scrolls out of the rectangle is lost, and the one left behind on the other side is
cleared to spaces, keeping its colors.

Only the part of the rectangle inside the window scrolls. A *direction* past *ScrollRight* does
nothing.

## Example ##

```
Program example;

Uses Screen, ScreenBlocks;

Var
    i : Byte;

Begin
    ClearScreen;
    DrawText(1, 10, 'moving right');
    For i := 1 To 20 Do Begin
        WaitVBlank;
        ScrollRect(1, 10, 40, 1, ScrollRight);
    End;
End.
```
