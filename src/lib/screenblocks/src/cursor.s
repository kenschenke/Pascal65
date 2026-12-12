;
; cursor.s
; Ken Schenke (kenschenke@gmail.com)
;
; Takes the KERNAL editor's cursor off while ScreenBlocks writes
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Screen's CursorOn has the editor flash the cursor from its raster
; interrupt, which puts back the cell under it the next time: a cell
; written while the cursor is drawn would get the old one back. ScreenBlocks
; can't see Screen's state, so it works from the editor's variables alone
; (plans/screenlib.md, "The editor"): it stops the flashing, puts the cell
; back if the cursor is drawn, and afterwards lets it flash again if it
; was.

.include "runtime.inc"

.p4510

.export hideCursor, showCursor

CURSSTATE = $111f               ; Bit 7 drawn, bit 6 not flashing (ESC E)
CURSOFF = $1120                 ; 0 to flash the cursor
CURSCHR = $1122                 ; Screen code under the cursor
CURSCOL = $1123                 ; Colour under the cursor
LINEPTR = $c4                   ; The cursor's row in screen RAM, 32 bits
COLLINE = $e0                   ; The row in colour RAM, the editor's own
CURCOL = $ec                    ; The cursor's column
SCRNPTRHI = $d061

.bss

savedOff: .res 1                ; CURSOFF as hideCursor found it

.code

; Stops the cursor flashing and puts back the cell under it if it is drawn,
; as the editor does ($EDB7). Z is kept.
.proc hideCursor
    php
    sei
    phz
    lda CURSOFF
    sta savedOff
    lda #$10
    sta CURSOFF
    bit CURSSTATE
    bpl DN                      ; Branch if not drawn
    lda CURSSTATE
    and #$40
    sta CURSSTATE
    lda LINEPTR                 ; Colour RAM is $FF80000 plus the row's
    sta COLLINE                 ; offset in screen RAM
    sec
    lda LINEPTR + 1
    sbc SCRNPTRHI
    sta COLLINE + 1
    lda #$f8
    sta COLLINE + 2
    lda #$0f
    sta COLLINE + 3
    ldz CURCOL
    lda CURSCOL
    nop
    sta (COLLINE),z
    lda CURSCHR
    nop
    sta (LINEPTR),z
DN: plz
    plp
    rts
.endproc

; Lets the cursor flash again if it was. Returns Z 0, as the runtime
; expects it.
.proc showCursor
    lda savedOff
    sta CURSOFF
    ldz #0
    rts
.endproc
