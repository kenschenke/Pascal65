(*
 * Ken Schenke (kenschenke@gmail.com)
 * 
 * Screen Library
 * 
 * Copyright (c) 2024
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit Screen;

Interface

(* Rows and columns start with 1 *)

// Attributes for SetAttributes (VIC-III). Add them to combine them.
Const
    AttrBlink = 1;
    AttrReverse = 2;
    AttrBold = 4;
    AttrUnderline = 8;

Procedure ClearScreen();
Procedure DrawChar(col, row : Byte; ch : Char);
Procedure DrawCharRaw(col, row : Byte; ch : Char);
Procedure DrawText(col, row : Byte; str : String);
Procedure DrawTextRaw(col, row : Byte; str : String);
Procedure GetScreenSize(Var cols, rows : Byte);
Procedure SetBackgroundColor(color : Byte);
Procedure SetBorderColor(color : Byte);
Procedure SetLowerCase;
Procedure SetReverse(reverse : Boolean);
Procedure SetScreenSize(cols, rows : Byte);
Procedure SetTextColor(color : Byte);          // 0-31, 16-31 bold
Procedure SetUpperCase;

// Cursor (the KERNAL's, so Write follows it)
Procedure GotoXY(col, row : Byte);
Function WhereX : Byte;
Function WhereY : Byte;
Procedure CursorOn;
Procedure CursorOff;

// Window (the KERNAL editor's)
Procedure Window(col1, row1, col2, row2 : Byte);
Procedure FullWindow;
Procedure ClrEol;
Procedure InsLine;
Procedure DelLine;

// Reading the screen, anywhere on it. A cell off the screen reads as 0.
Function GetChar(col, row : Byte) : Char;       // PETSCII
Function GetCharRaw(col, row : Byte) : Byte;    // Screen code
Function GetColor(col, row : Byte) : Byte;      // 0-31, 16-31 bold

// Attributes of the text drawn afterwards
Procedure SetAttributes(attrs : Byte);

// Timing: VIC-II raster lines, the text area 51 to 250
Procedure WaitVBlank;
Procedure WaitRaster(line : Word);

Implementation Library

End.
