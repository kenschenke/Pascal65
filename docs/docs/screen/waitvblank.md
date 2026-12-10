# WaitVBlank

Waits for the vertical blank.

## Declaration

    Uses Screen;

    Procedure WaitVBlank;

## Description

*WaitVBlank* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure waits for the raster to leave the text area, at the start of the bottom border (line
251). Changing the screen then, before the raster reaches the text again, avoids tearing and flicker.
It also times a loop to the frame rate: 50 times a second on PAL and 60 on NTSC.

If the raster is already in the border, it waits for the next frame's. It works while a raster callback
(*SetRasterCallback*) is running.

## Example ##

```
Program example;

Uses Screen;

Var
    col : Byte;

Begin
    ClearScreen;
    For col := 1 To 39 Do Begin
        WaitVBlank;
        DrawText(col, 10, ' o');
    End;
End.
```
