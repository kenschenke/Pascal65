;
; init.s
; Ken Schenke (kenschenke@gmail.com)
;
; Screen library init and cleanup
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "libshared.inc"

.export initScreenLibrary, cleanupScreenLibrary

.import textColor, attrs, reverse, resetCase, restoreCase
.import initCursor, cursorOff, initWindow, restoreWindow

; The loader zeros the library's BSS, but a program run again from memory
; finds it as the last run left it. A draw page a crashed program left in
; the shared library area isn't trusted (libshared.inc).
.proc initScreenLibrary
    lda #1
    sta textColor
    lda #0
    sta LS_TM_FLAGS
    sta reverse
    sta attrs
    jsr initCursor
    jsr initWindow
    jmp resetCase
.endproc

; Puts back what the library changed, so a program ends, normally or with
; a runtime error, on the KERNAL's screen: the cursor off and CHROUT's
; vector, the window, the editor's colour and the case. The attributes are
; only recorded, so clearing them puts nothing back.
.proc cleanupScreenLibrary
    lda #0
    sta attrs
    jsr cursorOff
    jsr initCursor
    jsr restoreWindow
    jmp restoreCase
.endproc
