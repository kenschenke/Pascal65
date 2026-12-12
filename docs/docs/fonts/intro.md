# Fonts Library

The **Fonts** library changes the font the text screen is drawn with: it
selects the MEGA65's ROM fonts, copies one to RAM, defines characters of
your own and loads fonts from disk. You must reference the library in a
*Uses* statement.

    Uses Fonts;

## Character sets

A character set, or charset, is 8 bytes for each character, one for each
row of pixels, top row first; the leftmost pixel is the byte's high bit.
The screen shows the characters of the charset at the address the VIC-IV
reads them from, which *SetCharset* and *GetCharset* set and read. A
charset can hold 512 characters, 4096 bytes: the first 256 are the upper
case set and the next 256 the lower case set, which the Screen library's
*SetLowerCase* and *SetUpperCase* switch between, whatever charset is in
use.

The KERNAL's own font is in the VIC-IV's own memory, which a program
can't read or change; the constant *InternalFont* selects it. The ROM
holds three fonts (*SelectRomFont*):

| Constant   | Address  | Font                                  |
|------------|----------|---------------------------------------|
| *RomFontA* | $29000   | The C64's set, with ASCII lower case  |
| *RomFontB* | $3D000   | A terminal style set                  |
| *RomFontC* | $2D000   | The C64's PETSCII set, the KERNAL's   |

## Fonts in RAM

To change characters, copy a ROM font to RAM with *CopyRomCharset* or
load one with *LoadCharset*, show it with *SetCharset*, then change
characters with *DefineChar*.

The library exports two addresses of free memory for fonts:

| Constant    | Address  | Room                                         |
|-------------|----------|----------------------------------------------|
| *FontArea*  | $1E700   | 4096 bytes: a 512-character set              |
| *FontArea2* | $1EF00   | 2048 bytes: a 256-character set              |

*FontArea2* is the second half of the 4096 bytes at *FontArea*, so use
one 512-character set at *FontArea* or two 256-character sets, one at
each. The free memory ends at $1F6FF: the routines never write past it,
so a 4096-byte font copied or loaded at *FontArea2* stops after 2048.

The routines write only to RAM: not below $2000, to the ROM ($20000 to
$3FFFF) or past $5FFFF. *DefineChar* and *LoadCharset* do nothing while
the KERNAL's font or a ROM font is in use.

## When the program ends

If the program changed the charset in use, the library puts back the one
it started with when the program ends, normally or with a runtime error.
Changing the screen's mode (the Screen library's *SetScreenSize*, or
printing the KERNAL's mode codes) puts back the KERNAL's font too.

## Example

```
Program FontDemo;

Uses Screen, Fonts;

Var
    smiley : CharBitmap = ($3C, $42, $A5, $81, $A5, $99, $42, $3C);

Begin
    ClearScreen;
    CopyRomCharset(FontArea);   // ROM font C
    SetCharset(FontArea);
    DefineChar(0, smiley);      // The @ sign, screen code 0
    Writeln('@ is a smiley');
End.
```
