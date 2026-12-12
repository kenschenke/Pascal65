# SetCharScale

Makes the characters larger.

## Declaration

    Uses TextMode;

    Procedure SetCharScale(xScale, yScale : Byte);

## Description

*SetCharScale* is a part of the TextMode library.  You must reference the TextMode library in a
*Uses* statement.

This procedure makes the characters *xScale* times as wide and *yScale* times as tall as the size
shows them (*SetTextSize*, or the KERNAL's 40x25, 80x25 or 80x50). The screen shows its top left
part: with a scale of 2 by 2 on an 80x25 screen, the first 40 columns of the first 12 rows. A scale
of 1 by 1 puts the characters back. A scale of 0 does nothing.

The characters can be made up to about 120 times as wide and 128 times as tall.

The MEGA65 emulator (xemu) shows only the width; the height is shown on a MEGA65.

When the program ends, the scale is put back to 1 by 1.

## Example ##

```
Program example;

Uses Screen, TextMode;

Begin
    SetTextSize(40, 25);
    DrawText(1, 1, 'big title');
    SetCharScale(2, 2);
End.
```
