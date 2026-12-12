# SetTextSize

Shows a text screen of any size.

## Declaration

    Uses TextMode;

    Procedure SetTextSize(cols, rows : Byte);

## Description

*SetTextSize* is a part of the TextMode library.  You must reference the TextMode library in a *Uses*
statement.

This procedure shows a cleared screen of *cols* columns and *rows* rows and makes it page 0: the
Screen and ScreenBlocks libraries draw on it. The columns can be 1 to 170 and the rows 1 to 50, with
at most 6144 characters in all. Any other size does nothing.

The characters are made narrower or wider so the columns fill the screen's width. Up to 25 rows,
each row is as tall as an 80x25 screen's; from 26 to 50 rows, each is as tall as an 80x50 screen's,
and the rows start at the top of the screen.

*SetTextSize* puts the scale (*SetCharScale*) and the scroll (*SetFineScroll*) back to 1 and 0,
shows page 0 and makes the Screen library draw on it. The charset in use is kept.

The KERNAL's screen editor can't follow the new size: *Write* and *Writeln* write to its own screen,
which isn't shown, and *Readln* and the Screen library's cursor and window routines don't work.

When the program ends, the screen it started with is shown again.

## Example ##

```
Program example;

Uses Screen, TextMode;

Begin
    SetTextSize(120, 50);
    DrawText(1, 50, 'the last row');
End.
```
