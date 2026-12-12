# SetAttributes

Sets the attributes of text drawn.

## Declaration

    Uses Screen;

    Procedure SetAttributes(attrs : Byte);

## Description

*SetAttributes* is a part of the screen library.  You must reference the screen library in a *Uses* statement.

This procedure sets the attributes that future calls to *DrawChar*, *DrawCharRaw*, *DrawText* and
*DrawTextRaw* give the characters they draw, with the text color. Add the constants to combine them:

|Constant     |Value|Effect                       |
|-------------|-----|-----------------------------|
|AttrBlink    |1    |The character blinks         |
|AttrReverse  |2    |The character is reversed    |
|AttrBold     |4    |The character is bold        |
|AttrUnderline|8    |The character is underlined  |

*SetAttributes(0)* turns them all off, as they are when a program starts. Bold is the same as a text
color of 16 through 31 (see *SetTextColor*), and bold with reverse shows the alternate palette's color.
*AttrReverse* is the VIC-III's reverse, kept in color RAM, so the screen code (and *GetCharRaw*) is
unchanged; *SetReverse* reverses with the screen code's bit 7 instead.

*ClearScreen*, *ClrEol*, *InsLine*, *DelLine* and *Write* use the text color without the attributes.

## Example ##

```
Program example;

Uses Screen;

Begin
    ClearScreen;
    SetAttributes(AttrUnderline + AttrBlink);
    DrawText(1, 1, 'Warning');
    SetAttributes(0);
End.
```
