# FullWindow

Makes the whole screen the window.

## Declaration

    Uses Screen;

    Procedure FullWindow;

## Description

*FullWindow* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure ends the window set by *Window*, so the whole screen is the window again, and moves the
cursor to the top left.

## Example ##

```
Program example;

Uses Screen;

Begin
    Window(1, 1, 40, 10);
    Writeln('Top of the screen');
    FullWindow;
End.
```
