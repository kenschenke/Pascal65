# SetDrawPage

Chooses the page the Screen libraries draw on.

## Declaration

    Uses TextMode;

    Procedure SetDrawPage(page : Byte);

## Description

*SetDrawPage* is a part of the TextMode library.  You must reference the TextMode library in a
*Uses* statement.

This procedure makes the Screen and ScreenBlocks libraries draw on, and read from, page 0 or page 1,
whether that page is shown or not. Any other page does nothing. Until a program calls
*SetDrawPage*, and after each *SetTextSize*, they draw on the page shown.

Page 1 is cleared the first time it is used, and again after each *SetTextSize*.

Drawing a screen on the page that isn't shown, then showing it with *ShowPage*, changes the whole
screen at once, without flicker.

## Example ##

```
Program example;

Uses Screen, ScreenBlocks, TextMode;

Var
    page, i : Byte;

Begin
    page := 1;
    For i := 1 To 20 Do Begin
        SetDrawPage(page);
        FillRect(1, 1, 80, 25, ' ');
        DrawText(i, 10, 'moving');
        ShowPage(page);
        page := 1 - page;
    End;
    ShowPage(0);
End.
```
