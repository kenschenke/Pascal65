# TextMode Library

The **TextMode** library goes past the KERNAL's three text modes (40x25,
80x25 and 80x50): text sizes of your own, larger characters, smooth
scrolling and two pages of text, one shown while the program draws on
the other. You must reference the library in a *Uses* statement.

    Uses Screen, TextMode;

Draw with the Screen library's drawing routines (*DrawText*,
*DrawChar* and the rest) and the ScreenBlocks library's. They follow the
size and the page the TextMode library sets.

## Sizes

*SetTextSize* shows any number of columns from 1 to 170 and rows from 1
to 50, up to 6144 characters in all, such as 100x30, 120x50 or 60x20.
The characters are made narrower or wider so the columns fill the
screen's width. Up to 25 rows are as tall as the KERNAL's 80x25 rows;
26 to 50 rows are as tall as its 80x50 rows, from the top of the screen.

*SetCharScale* makes the characters two or more times as wide or tall,
and *SetFineScroll* moves them a pixel at a time, for smooth scrolling.

## The KERNAL's screen

The KERNAL's screen editor, which *Write*, *Writeln*, *Readln* and the
Screen library's cursor and window routines use, knows only its own
three modes. Once a program calls *SetTextSize*:

  - *Write* and *Writeln* write to the KERNAL's screen, which isn't
    shown, and *Readln* and the Screen library's *GotoXY*, *WhereX*,
    *WhereY*, *Window*, *ClrEol*, *InsLine*, *DelLine* and *ClearScreen*
    don't work. Clear a screen with the ScreenBlocks library's
    *FillRect*.
  - The Screen library's drawing routines, *GetScreenSize* and the
    ScreenBlocks library's routines work anywhere on the new size.

*SetTextSize* clears the new size and leaves the KERNAL's screen as it
was.

## Pages

Page 0 is the screen the program started with, or the size
*SetTextSize* set. Page 1 is a second screen of the same size.
*ShowPage* shows either page, and *SetDrawPage* chooses the page the
Screen and ScreenBlocks libraries draw on and read, shown or not. Until
the program calls *SetDrawPage*, they draw on the page shown.

Page 1 is cleared the first time it is used, and again after each
*SetTextSize*.

**Never print while page 1 is shown.** *Write*, *Writeln* and *Readln*
would write over the program in memory. Show page 0 first.

## When the program ends

When the program ends, normally or with a runtime error, the library
puts back the screen it started with: the KERNAL's mode, the size, the
scale, the scroll and page 0. What was printed with *Write* is still
there, a runtime error's message included.

## Memory

| Memory                 | Address               | Size  |
|------------------------|-----------------------|-------|
| Page 0 (*SetTextSize*) | $40800 - $41FFF       | 6144  |
| Page 0 color           | $FF84000 - $FF857FF   | 6144  |
| Page 1                 | $12000 - $137FF       | 6144  |
| Page 1 color           | $FF82000 - $FF837FF   | 6144  |

Page 1 shares its memory with the graphics modes' screen, so a program
can't use page 1 and a graphics mode at once.

## Example

```
Program SizeDemo;

Uses Screen, TextMode;

Var
    i : Byte;

Begin
    SetTextSize(100, 30);
    DrawText(1, 1, 'one hundred columns');
    For i := 1 To 30 Do DrawText(100, i, '*');
    // ... the program ends on the KERNAL's screen again
End.
```
