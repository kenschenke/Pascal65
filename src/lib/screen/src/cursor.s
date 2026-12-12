;
; cursor.s
; Ken Schenke (kenschenke@gmail.com)
;
; The KERNAL editor's cursor: GotoXY, WhereX, WhereY, CursorOn, CursorOff
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; The cursor is the KERNAL editor's, so Write follows it. Rows and columns
; are 1-based on the whole screen, not the window.
;
; The editor flashes the cursor from its raster interrupt while CURSOFF is
; 0: every CURSCNT frames it reverses the cell at the cursor, keeping the
; cell's screen code and colour in CURSCHR and CURSCOL, and puts them back
; the next time. Only its own wait for a key turns it on and off (ROM
; 920413, $EDB1 and $EDB7); CHROUT and PLOT don't, so a character written
; or a cursor moved while it is drawn would have the old cell put back on
; top of it. So while the cursor is on, the library hooks CHROUT's vector
; to take the cursor off around each character, and its own routines that
; write the screen or move the cursor take it off too (hideCursor and
; showCursor, which nest).

.include "runtime.inc"
.include "cbm_kernal.inc"

.p4510

.export gotoXY, whereX, whereY, cursorOn, cursorOff
.export hideCursor, showCursor, plotAbs, initCursor, retByte

CURSSTATE = $111f               ; Bit 7 drawn, bit 6 not flashing (ESC E)
CURSOFF = $1120                 ; 0 to flash the cursor
CURSCNT = $1121                 ; Frames to the next flash
CURSCHR = $1122                 ; Screen code under the cursor
CURSCOL = $1123                 ; Colour under the cursor
LINEPTR = $c4                   ; The cursor's row in screen RAM, 32 bits
COLLINE = $e0                   ; The row in colour RAM, the editor's own
WINTOP = $e5
WINLEFT = $e6
CURROW = $eb                    ; The cursor's row, absolute and 0-based
CURCOL = $ec                    ; Its column
SCRNPTRHI = $d061
IBSOUT = $0326                  ; CHROUT's vector

.bss

cursorShown: .res 1             ; Non-zero while CursorOn has the cursor on
hideDepth: .res 1               ; hideCursor calls not yet shown again
oldChrout: .res 2               ; CHROUT's vector before the hook

.rodata

hookAddr: .addr chroutHook

.code

; Called by init
.proc initCursor
    lda #0
    sta cursorShown
    sta hideDepth
    rts
.endproc

.proc gotoXY
    jsr hideCursor
    lda #0                      ; Get the first parameter (column)
    jsr rtLibLoadParam
    sta tmp1
    lda #1                      ; Get the second parameter (row)
    jsr rtLibLoadParam
    tax
    dex
    ldy tmp1
    dey
    jsr plotAbs
    jmp showCursor
.endproc

; Moves the cursor to the row in X and the column in Y, absolute and
; 0-based. Returns the carry set, without moving it, for a cell outside the
; window. PLOT is relative to the window.
.proc plotAbs
    txa
    sec
    sbc WINTOP
    bcc NO                      ; Branch if above the window
    tax
    tya
    sec
    sbc WINLEFT
    bcc NO                      ; Branch if left of the window
    tay
    clc
    jmp PLOT                    ; Checks the bottom right edges
NO: rts
.endproc

.proc whereX
    lda CURCOL
    bra ret
.endproc

.proc whereY
    lda CURROW
    ; Fall through to ret
.endproc

; Returns A plus 1 as a Byte
.proc ret
    inc a
    ; Fall through to retByte
.endproc

; Returns A as a Byte. Also used by read.s.
.proc retByte
    ldx #0
    stx sreg
    stx sreg + 1
    jmp rtLibReturnValue
.endproc

.proc cursorOn
    lda cursorShown
    bne DN                      ; Branch if already on
    php
    sei
    lda IBSOUT
    sta oldChrout
    lda IBSOUT + 1
    sta oldChrout + 1
    lda hookAddr
    sta IBSOUT
    lda hookAddr + 1
    sta IBSOUT + 1
    lda #1
    sta cursorShown
    sta CURSCNT                 ; Show it at the next frame
    dec a
    sta CURSOFF
    plp
DN: rts
.endproc

; Also called by cleanup
.proc cursorOff
    php
    sei
    lda cursorShown
    beq :+
    lda #0
    sta cursorShown
    lda oldChrout
    sta IBSOUT
    lda oldChrout + 1
    sta IBSOUT + 1
:   jsr hideCell
    plp
    rts
.endproc

.proc chroutHook
    jsr hideCursor
    jsr CO
    jmp showCursor
CO: jmp (oldChrout)
.endproc

; Takes the cursor off until the matching showCursor. A, X, Y, Z and the
; flags are kept.
.proc hideCursor
    php
    inc hideDepth
    plp
    ; Fall through to hideCell
.endproc

; Stops the cursor flashing and puts back the cell under it if it is drawn,
; as the editor does ($EDB7). A, X, Y, Z and the flags are kept.
.proc hideCell
    php
    sei
    pha
    phz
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
    pla
    plp
    rts
.endproc

; Lets the cursor flash again, if CursorOn turned it on, once every
; hideCursor has been matched. A, X, Y, Z and the flags are kept.
.proc showCursor
    php
    sei
    dec hideDepth
    bne DN
    pha
    lda cursorShown
    beq :+
    lda #0
    sta CURSOFF
:   pla
DN: plp
    rts
.endproc
