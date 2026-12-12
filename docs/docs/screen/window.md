# Window

Sets the window.

## Declaration

    Uses Screen;

    Procedure Window(col1, row1, col2, row2 : Byte);

## Description

*Window* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure makes the rectangle from column *col1*, row *row1* (its top left) to column *col2*, row
*row2* (its bottom right) the window, and moves the cursor to its top left. Rows and columns are
1-based on the whole screen, and the corners are included.

The window is the KERNAL editor's, so *Write* and *Writeln* stay inside it and scroll it, and the
library's routines that write the screen (*DrawText*, *ClearScreen*, *ClrEol* and the rest) draw only
inside it. *GotoXY*, *WhereX* and *WhereY* still count from the screen's top left. Reading the screen
(*GetChar*) isn't limited to the window.

A window off the screen, or with its corners the wrong way round, is ignored. *FullWindow*,
*SetScreenSize* and the end of the program end the window.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    Window(10, 5, 30, 15);
    ClearScreen;  // Clears only the window
    Writeln('Inside the window');
    FullWindow;
End.
```
