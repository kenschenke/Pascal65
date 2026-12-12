# SaveRect

Saves a rectangle of the screen.

## Declaration

    Uses ScreenBlocks;

    Function SaveRect(col, row, width, height : Byte) : Word;

## Description

*SaveRect* is a part of the ScreenBlocks library.  You must reference the ScreenBlocks library in a
*Uses* statement.

This function copies the characters and colors of the rectangle whose top left is column *col*, row
*row* (1-based), *width* columns wide and *height* rows high to the program's heap, with its position
and size, and returns a handle for *RestoreRect*. Any part of the screen can be saved, inside the
window or not; the part of the rectangle off the screen is left out. If none of it is on the screen,
nothing is saved and the handle is 0.

The rectangle takes two bytes a cell, plus four, of the heap until *RestoreRect* frees it. Saving more
than the heap holds is a runtime error (out of memory).

## Example ##

See *RestoreRect*.
