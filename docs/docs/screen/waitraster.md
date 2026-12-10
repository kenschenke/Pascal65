# WaitRaster

Waits for a raster line.

## Declaration

    Uses Screen;

    Procedure WaitRaster(line : Word);

## Description

*WaitRaster* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure waits for the raster to reach *line*. Lines are the VIC-II's: 0 through 311 on PAL and
0 through 262 on NTSC. The text area is lines 51 through 250 in every screen size, 8 lines a row
with 25 rows and 4 with 50, so in 25 rows row *r* starts at line 43 + 8 * *r*.

It waits for the next time the raster reaches the line, a whole frame if it is on the line already. A
line past the frame's last is reached at the end of the frame. It works while a raster callback
(*SetRasterCallback*) is running, but the callback can make it return a few lines late.

## Example ##

```
Program example;

Uses Screen;

Var
    i : Word;
    border : Byte;

Begin
    border := Peek($D020) & 15;
    For i := 1 To 250 Do Begin
        WaitRaster(51);
        SetBorderColor(2);   // Red beside the first row of text
        WaitRaster(59);
        SetBorderColor(border);
    End;
End.
```
