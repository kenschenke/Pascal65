# Screen Library

The **Screen** library draws and reads text on the MEGA65's screen, and
works with *Write* and *Writeln* rather than around them. You must
reference the library in a *Uses* statement.

    Uses Screen;

## Rows and columns

Rows and columns start at 1, at the screen's top left, in every routine,
whatever the window. A screen is 80x25 (the default), 80x50 or 40x25 (see
*SetScreenSize*), and *GetScreenSize* gives its size. The library reads
the screen's layout from the VIC-IV each time it draws, so it follows a
size changed by *SetScreenSize*, by printing an ESC code or by the
program itself.

Nothing is drawn off the screen: a row or column of 0, or past the last,
draws nothing, and text stops at the right edge rather than wrapping.

## The cursor and the window

The cursor and the window are the KERNAL editor's, the ones *Write* and
*Writeln* use. *GotoXY* moves the cursor for both *Write* and the
library, and *WhereX* and *WhereY* tell where *Write* left it. The
cursor isn't shown while a program runs; *CursorOn* shows it.

*Window* limits the screen to a rectangle. *Write* stays inside it and
scrolls it, and the library's drawing and clearing routines write only
inside it. *FullWindow* makes the whole screen the window again.

## Colors and attributes

*SetTextColor* sets the color of the text the library draws, 0 through
15, or 16 through 31 for the same colors in bold. *ClearScreen*,
*ClrEol*, *InsLine* and *DelLine* clear in it too, and *Write* uses it
after one of them. *SetAttributes* adds blink, reverse, bold and
underline to the text the library draws.

*DrawChar* and *DrawText* take PETSCII, as *Write* does. *DrawCharRaw*
and *DrawTextRaw* take screen codes. *GetChar*, *GetCharRaw* and
*GetColor* read a cell back.

The **ScreenBlocks** library fills, colors, scrolls, boxes, saves and
restores rectangles of the screen, in the same rows, columns and window.

The **Fonts** library selects the ROM fonts and defines and loads fonts
in RAM. *SetLowerCase* and *SetUpperCase* switch the case of any of them.

The **TextMode** library shows text sizes of your own, larger
characters, smooth scrolling and a second page. The drawing routines
follow its size, and draw on the page it chooses.

## Timing

*WaitVBlank* and *WaitRaster* wait for the raster to reach a line, to
change the screen without tearing or to time a loop to the frame rate.

## The end of the program

When a program ends, normally or with a runtime error, the library puts
back what it changed: the cursor, the window, *Write*'s color and the
case (*SetLowerCase*, *SetUpperCase*).
