(*
 * Ken Schenke (kenschenke@gmail.com)
 *
 * TextMode Library: custom text sizes, scaling, fine scroll and pages
 *
 * Copyright (c) 2026
 * Use of this source code is governed by an MIT-style
 * license that can be found in the LICENSE file or at
 * https://opensource.org/licenses/MIT
*)

Unit TextMode;

Interface

Procedure SetTextSize(cols, rows : Byte);
Procedure SetCharScale(xScale, yScale : Byte);
Procedure SetFineScroll(x, y : Byte);
Procedure SetDrawPage(page : Byte);
Procedure ShowPage(page : Byte);

Implementation Library

End.
