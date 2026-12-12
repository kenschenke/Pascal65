;
; scroll.s
; Ken Schenke (kenschenke@gmail.com)
;
; ScrollRect
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; ScrollRect moves the cells of the rectangle (once clipped to the window)
; one cell, screen codes and colours, and clears the row or column left
; behind to spaces, keeping its colours. Up, down and left are DMA copies:
; a row to the row next to it, or a row to itself one cell left, which a
; forward copy does right. A forward copy one cell right would copy the
; first cell along the row (plans/screenlib.md, "DMA"), so right is a
; backward copy by the CPU.

.include "runtime.inc"
.include "blocks.inc"

.p4510

.export scrollRect

.import params, loadParams, clipRect, rFirst, rCount, eachRow
.import fillVal, fillRowAddr, setSrc, setDst
.import cellAddr, dmaRun, dmaSrc
.import hideCursor, showCursor

.bss

srcCol: .res 4                  ; copyRow's source row in colour RAM
rowY: .res 1                    ; The row copied to, 0-based
rowsLeft: .res 1                ; Rows still to copy
copyN: .res 1                   ; Cells a row copies left or right

.rodata

leftRowAddr: .addr leftRow
rightRowAddr: .addr rightRow

.code

; ScrollRect(col, row, width, height, direction). A direction past
; ScrollRight does nothing.
.proc scrollRect
    ldx #5
    jsr loadParams
    lda #0
    jsr clipRect
    bcs DN
    jsr hideCursor
    lda #SC_SPACE
    sta fillVal
    lda params + 4
    beq UP
    cmp #SCROLL_DOWN
    beq DOWN
    cmp #SCROLL_LEFT
    beq LEFT
    cmp #SCROLL_RIGHT
    beq RIGHT
    jmp showCursor
DN: rts

    ; Each row from the second moves up one, then the last is cleared
UP: ldx rCount + 1
    dex
    beq UC                      ; Branch if one row: only clear it
    stx rowsLeft
    lda rFirst + 1
    sta rowY
:   ldy rowY
    tya
    inc a
    jsr copyRow
    inc rowY
    dec rowsLeft
    bne :-
UC: lda rFirst + 1
    clc
    adc rCount + 1
    dec a
    sta rFirst + 1              ; The last row
    bra ONEROW

    ; Each row to the second last moves down one, from the bottom, then
    ; the first is cleared
DOWN:
    ldx rCount + 1
    dex
    beq ONEROW
    stx rowsLeft
    lda rFirst + 1
    clc
    adc rCount + 1
    dec a
    sta rowY                    ; The last row
:   ldy rowY
    tya
    dec a
    jsr copyRow
    dec rowY
    dec rowsLeft
    bne :-
ONEROW:
    lda #1
    sta rCount + 1
    bra CLEAR

    ; Each column from the second moves left one, then the last is cleared
LEFT:
    ldx rCount
    dex
    beq LC
    stx copyN
    forRows leftRowAddr
LC: lda rFirst
    clc
    adc rCount
    dec a
    sta rFirst                  ; The last column
    bra ONECOL

    ; Each column to the second last moves right one, then the first is
    ; cleared
RIGHT:
    ldx rCount
    dex
    beq ONECOL
    stx copyN
    forRows rightRowAddr
ONECOL:
    lda #1
    sta rCount
CLEAR:
    forRows fillRowAddr
    jmp showCursor
.endproc

; Copies the rectangle's cells in the row in A to the row in Y
.proc copyRow
    phy
    tay
    ldx rFirst
    jsr cellAddr
    ldx #ptr1
    jsr setSrc
    ldx #3
:   lda ptr3,x
    sta srcCol,x
    dex
    bpl :-
    ply
    ldx rFirst
    jsr cellAddr
    ldx #ptr1
    jsr setDst
    lda #DMA_COPY
    ldx rCount
    jsr dmaRun
    ldx #3
:   lda srcCol,x
    sta dmaSrc,x
    dex
    bpl :-
    ldx #ptr3
    jsr setDst
    lda #DMA_COPY
    ldx rCount
    jmp dmaRun
.endproc

; Copies a row's cells from the second one left (eachRow)
.proc leftRow
    ldx #ptr1
    jsr leftCopy
    ldx #ptr3
    ; Fall through to leftCopy
.endproc

; Copies copyN bytes at the 32-bit address in zero page at X plus 1 to the
; address
.proc leftCopy
    phx
    jsr setDst
    plx
    jsr setSrc
    inc dmaSrc                  ; Plus 1, in 32 bits
    bne :+
    inc dmaSrc + 1
    bne :+
    inc dmaSrc + 2
    bne :+
    inc dmaSrc + 3
:   lda #DMA_COPY
    ldx copyN
    jmp dmaRun
.endproc

; Copies a row's cells to the second last one right (eachRow), from the
; right: the cell at copyN - 1 to copyN, and so on down to 0
.proc rightRow
    ldz copyN
:   dez
    nop
    lda (ptr1),z
    inz
    nop
    sta (ptr1),z
    dez
    nop
    lda (ptr3),z
    inz
    nop
    sta (ptr3),z
    dez
    bne :-
    rts
.endproc
