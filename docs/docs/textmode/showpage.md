# ShowPage

Shows a page.

## Declaration

    Uses TextMode;

    Procedure ShowPage(page : Byte);

## Description

*ShowPage* is a part of the TextMode library.  You must reference the TextMode library in a *Uses*
statement.

This procedure shows page 0 or page 1. Any other page does nothing. Page 0 is the screen the program
started with, or the size *SetTextSize* set; page 1 is a second screen of the same size, cleared the
first time it is used.

Until the program calls *SetDrawPage*, the Screen and ScreenBlocks libraries draw on the page shown.

**Never print while page 1 is shown.** *Write*, *Writeln* and *Readln* would write over the program
in memory. Show page 0 first.

When the program ends, page 0 is shown again.

## Example ##

```
Program example;

Uses Screen, TextMode;

Begin
    SetDrawPage(1);
    DrawText(1, 1, 'the second page');
    ShowPage(1);
    // ... wait a while
    ShowPage(0);
    Writeln('back on page 0');
End.
```
