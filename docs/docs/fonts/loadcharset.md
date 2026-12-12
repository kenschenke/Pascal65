# LoadCharset

Loads a font from disk.

## Declaration

    Uses Fonts;

    Function LoadCharset(filename : String) : Boolean;

## Description

*LoadCharset* is a part of the Fonts library.  You must reference the Fonts library in a *Uses*
statement.

This function reads the file *filename* into the charset in use, from its first character, which
must be in RAM (see *SetCharset*). The file is the characters' bytes alone, 8 for each character,
with no load address, and it can be a SEQ or a PRG file. It's read from the drive the program was
loaded from.

It returns *True* if the whole file was read. It returns *False* if the file is missing or can't be
read, the name is empty, the KERNAL's font or a ROM font is in use, or the file is longer than the
room for it: 4096 bytes, or 2048 at *FontArea2*. A file that is too long or fails part way leaves
the charset partly loaded.

## Example ##

```
Program example;

Uses Fonts;

Begin
    SetCharset(FontArea);
    If Not LoadCharset('myfont') Then
        SetCharset(InternalFont);
End.
```
