;
; screenblocks.s
; Ken Schenke (kenschenke@gmail.com)
;
; Jump table for the ScreenBlocks library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; The first two entries are init and cleanup, then one per routine in the
; order of screenblocks.pas. A change here changes __JMPTBLSIZE__ in
; screenblocks.cfg.

.import fillRect, colorRect, scrollRect, drawBox, saveRect, restoreRect

.export reverse

.include "libshared.inc"

.segment "JMPTBL"

jmp initBlocks
jmp cleanupBlocks
jmp fillRect
jmp colorRect
jmp scrollRect
jmp drawBox
jmp saveRect
jmp restoreRect

.code

; The library keeps nothing between calls: each routine reads the layout
; and the window again, the cursor is put back as each routine found it,
; and a saved rectangle is a block in the program's heap. So cleanup has
; nothing to do, and init only clears a draw page a crashed program left
; in the shared library area (libshared.inc), which syncLayout reads.
initBlocks:
    lda #0
    sta LS_TM_FLAGS
cleanupBlocks:
    rts

.rodata

; Screen's toScreenCode (util.s) adds SetReverse's bit, which ScreenBlocks
; can't see: FillRect draws characters as they are.
reverse: .byte 0
