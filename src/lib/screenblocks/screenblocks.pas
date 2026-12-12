(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * ScreenBlocks Library: rectangles of the text screen
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit ScreenBlocks;

Interface

(* Rows and columns start with 1, on the whole screen. Nothing outside
   the window (Screen's Window) is written. *)

// Directions for ScrollRect
Const
    ScrollUp = 0;
    ScrollDown = 1;
    ScrollLeft = 2;
    ScrollRight = 3;

Procedure FillRect(col, row, width, height : Byte; ch : Char);
Procedure ColorRect(col, row, width, height, color : Byte);
Procedure ScrollRect(col, row, width, height, direction : Byte);
Procedure DrawBox(col, row, width, height, color : Byte);
Function SaveRect(col, row, width, height : Byte) : Word;
Procedure RestoreRect(handle : Word);

Implementation Library

End.
