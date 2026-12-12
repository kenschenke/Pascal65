;
; saverect.s
; Ken Schenke (kenschenke@gmail.com)
;
; SaveRect and RestoreRect
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; SaveRect copies a rectangle's screen codes and colours to a block in the
; program's heap and returns the block's address, below $C000, as a Word.
; The block holds the rectangle's column, row, width and height (SAVED_*
; in blocks.inc), then each row's screen codes and colours. RestoreRect
; writes them back where they were and frees the block. It doesn't record
; the layout: after a mode change the rectangle is restored at the same
; column and row of the new one, clipped like any other write.

.include "runtime.inc"
.include "blocks.inc"

.p4510

.export saveRect, restoreRect

.import params, loadParams, clipRect, rFirst, rCount, rSkip, eachRow
.import setSrc, setDst, dmaRun, dmaSrc
.import hideCursor, showCursor

MULTINA = $d770
MULTINB = $d774
MULTOUT = $d778

rowPtr = intOp1                 ; The row in the block, 32 bits with intOp2

.bss

block: .res 2                   ; The block's address
savedW: .res 1                  ; The saved rectangle's width
stride: .res 2                  ; A row's bytes in the block

.rodata

saveRowAddr: .addr saveRow
restoreRowAddr: .addr restoreRow

.code

; SaveRect(col, row, width, height). Reading writes nothing, so the
; rectangle is clipped to the screen, not the window, as Screen's GetChar
; reads anywhere. Returns 0 if none of it is on the screen.
.proc saveRect
    ldx #4
    jsr loadParams
    lda #1
    jsr clipRect
    bcc :+
    lda #0
    tax
    beq RT

    ; The block is 2 bytes a cell plus the header. A size of $8000 or
    ; more (X $80 or more) is the heap's out of memory error. ($FFFF
    ; would ask for the heap's top.)
:   ldx #3
    lda #0
:   sta MULTINA,x
    sta MULTINB,x
    dex
    bpl :-
    lda rCount
    sta MULTINA
    sta savedW
    lda rCount + 1
    sta MULTINB
    lda MULTOUT
    asl a
    tay
    lda MULTOUT + 1
    rol a
    tax
    bcs BG                      ; Branch if 2 bytes a cell is past $FFFF
    tya
    clc
    adc #SAVED_CELLS
    bcc AL
    inx
    bne AL
BG: ldx #$80
AL: jsr rtHeapAlloc
    sta block
    stx block + 1
    sta rowPtr
    stx rowPtr + 1
    ldy #0
    sty rowPtr + 2
    sty rowPtr + 3
    ldy #SAVED_COL
    lda rFirst
    sta (rowPtr),y
    iny                         ; SAVED_ROW
    lda rFirst + 1
    sta (rowPtr),y
    iny                         ; SAVED_WIDTH
    lda rCount
    sta (rowPtr),y
    iny                         ; SAVED_HEIGHT
    lda rCount + 1
    sta (rowPtr),y
    jsr setStride
    lda #SAVED_CELLS
    jsr addRowPtr

    jsr hideCursor
    forRows saveRowAddr
    jsr showCursor
    lda block
    ldx block + 1
RT: ldy #0
    sty sreg
    sty sreg + 1
    jmp rtLibReturnValue
.endproc

; RestoreRect(handle). A handle of 0 does nothing.
.proc restoreRect
    lda #0
    jsr rtLibLoadParam
    sta block
    stx block + 1
    sta rowPtr
    stx rowPtr + 1
    ora block + 1
    beq DN
    ldy #0
    sty rowPtr + 2
    sty rowPtr + 3
    ldy #SAVED_HEIGHT           ; The header is the rectangle as params has
:   lda (rowPtr),y              ; it, with the column and row 0-based
    sta params,y
    dey
    bpl :-
    inc params                  ; 1-based
    inc params + 1
    lda params + 2
    sta savedW
    jsr setStride
    lda #0
    jsr clipRect
    bcs FR                      ; Branch if none of it is in the window

    ; The first row and column the window leaves
    lda #SAVED_CELLS
    jsr addRowPtr
    lda rSkip
    jsr addRowPtr
    ldx rSkip + 1
    beq RS
:   jsr nextRow
    dex
    bne :-
RS: jsr hideCursor
    forRows restoreRowAddr
    jsr showCursor
FR: lda block
    ldx block + 1
    jmp rtHeapFree
DN: rts
.endproc

; A row in the block is savedW screen codes, then savedW colours
.proc setStride
    lda savedW
    asl a
    sta stride
    lda #0
    rol a
    sta stride + 1
    rts
.endproc

; Adds A to rowPtr. X and Y are kept.
.proc addRowPtr
    clc
    adc rowPtr
    sta rowPtr
    bcc :+
    inc rowPtr + 1
:   rts
.endproc

; Moves rowPtr to the next row. X and Y are kept.
.proc nextRow
    lda stride
    jsr addRowPtr
    lda rowPtr + 1
    clc
    adc stride + 1
    sta rowPtr + 1
    rts
.endproc

; Points dmaSrc (setSrc) or dmaDst (setDst) at the row's colours: rowPtr
; plus savedW. dmaDst is dmaSrc plus 4 (dma.s). Y is 0 or 4.
.proc colorsAt
    lda rowPtr
    clc
    adc savedW
    sta dmaSrc,y
    lda rowPtr + 1
    adc #0
    sta dmaSrc + 1,y
    lda #0
    sta dmaSrc + 2,y
    sta dmaSrc + 3,y
    rts
.endproc

; Copies a row of the rectangle to the block (eachRow)
.proc saveRow
    ldx #ptr1
    jsr setSrc
    ldx #rowPtr
    jsr setDst
    lda #DMA_COPY
    ldx rCount
    jsr dmaRun
    ldx #ptr3
    jsr setSrc
    ldy #4
    jsr colorsAt
    lda #DMA_COPY
    ldx rCount
    jsr dmaRun
    jmp nextRow
.endproc

; Copies a row of the block to the screen (eachRow)
.proc restoreRow
    ldx #rowPtr
    jsr setSrc
    ldx #ptr1
    jsr setDst
    lda #DMA_COPY
    ldx rCount
    jsr dmaRun
    ldy #0
    jsr colorsAt
    ldx #ptr3
    jsr setDst
    lda #DMA_COPY
    ldx rCount
    jsr dmaRun
    jmp nextRow
.endproc
