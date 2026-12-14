;
; scrloadaddr.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The load address of the screens file (edscreens), as loadaddr.s writes
; the overlay's: the window, __SCRWIN__ in cfg-mega65.cfg.

.import __SCRWIN__

.segment "SCRADDR"

.addr __SCRWIN__
