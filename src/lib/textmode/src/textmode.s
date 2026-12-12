;
; textmode.s
; Ken Schenke (kenschenke@gmail.com)
;
; Jump table for the TextMode library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; The first two entries are init and cleanup, then one per routine in the
; order of textmode.pas. A change here changes __JMPTBLSIZE__ in
; textmode.cfg.

.import initTextMode, cleanupTextMode
.import setTextSize, setCharScale, setFineScroll, setDrawPage, showPage

.segment "JMPTBL"

jmp initTextMode
jmp cleanupTextMode
jmp setTextSize
jmp setCharScale
jmp setFineScroll
jmp setDrawPage
jmp showPage
