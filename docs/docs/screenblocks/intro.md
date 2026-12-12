# ScreenBlocks Library

The **ScreenBlocks** library works on rectangles of the text screen: it
fills them, colors them, scrolls them, draws boxes around them, and saves
and restores them. It is a library of its own, so a program that only
draws text with the **Screen** library doesn't carry it. You must
reference the library in a *Uses* statement, usually with Screen.

    Uses Screen, ScreenBlocks;

## Rectangles

A rectangle is a column and row, its top left, and a width and height.
Rows and columns start at 1, at the screen's top left, as in the Screen
library, and the library reads the screen's layout each time, so it works
in 80x25, 80x50 and 40x25.

Nothing is written outside the window (Screen's *Window*, or the whole
screen): the part of a rectangle outside it is left out. A rectangle
starting at column or row 0 loses that column or row, and one running
past the right edge stops there rather than wrapping.

## Colors

*ColorRect* and *DrawBox* take a color as Screen's *SetTextColor* does:
0 through 15, or 16 through 31 for the same colors in bold. They keep a
cell's blink, reverse and underline attributes (*SetAttributes*).
ScreenBlocks can't see Screen's text color, so *DrawBox* takes its color
as a parameter, and *FillRect* writes characters only.

*ScrollRect*, *SaveRect* and *RestoreRect* move each cell's color with
its character, attributes and all.

## Saving and restoring

*SaveRect* copies a rectangle's characters and colors to the program's
heap and returns a handle; *RestoreRect* puts them back and frees the
memory. Use them to show a popup over the screen and take it away again.
Every *SaveRect* needs a *RestoreRect*, or its memory stays in use.

## The cursor

The library takes the cursor (Screen's *CursorOn*) off while it writes,
so a cell under the cursor isn't put back as it was.
