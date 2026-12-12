;
; rect.s
; Ken Schenke (kenschenke@gmail.com)
;
; Parameters, clipping and the rows of a rectangle
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; A rectangle is a column and row (1-based, on the whole screen) and a
; width and height. clipRect cuts it to the window (the KERNAL editor's,
; cut to the screen, as Screen's drawing routines clip) or to the screen,
; and eachRow calls a routine for each row left.

.include "runtime.inc"
.include "blocks.inc"

.p4510

.export params, loadParams, clipRect, rFirst, rCount, rSkip
.export eachRow, fillRow, colorRow, setColor, fillVal, colVal
.export setSrc, setDst, fillRowAddr, colorRowAddr

.import syncLayout, cellAddr, numCols, numRows
.import clipLeft, clipTop, clipRight, clipBottom
.import dmaRun, dmaSrc

.bss

params: .res 5                  ; Column, row, width, height and the fifth
limLo: .res 2                   ; The cells allowed, 0-based and inclusive:
limHi: .res 2                   ; left and top, then right and bottom
; The rectangle once clipped (clipRect), horizontal then vertical
rFirst: .res 2                  ; The first column and row, 0-based
rCount: .res 2                  ; Columns and rows
rSkip: .res 2                   ; Columns and rows cut off the left and top
spFirst: .res 1                 ; clipSpan's first cell, 1-based
spEnd: .res 2                   ; Its cell after the last, 1-based
rowY: .res 1                    ; eachRow's row, 0-based
rowsLeft: .res 1                ; Its rows still to do
rowVec: .res 2                  ; Its routine
fillVal: .res 1                 ; The screen code fillRow writes
colVal: .res 1                  ; The colour colorRow writes (setColor)

.rodata

fillRowAddr: .addr fillRow
colorRowAddr: .addr colorRow

.code

; Loads the first X parameters' low bytes into params
.proc loadParams
    dex
:   phx
    txa
    jsr rtLibLoadParam
    plx
    sta params,x
    dex
    bpl :-
    rts
.endproc

; Clips the rectangle in params to the window (A 0) or the screen (A not
; 0), leaving it in rFirst, rCount and rSkip. Returns the carry set if
; nothing is left. Reads the layout first (syncLayout), since a program may
; change the mode at any time.
.proc clipRect
    pha
    jsr syncLayout
    pla
    bne SC
    lda clipLeft
    sta limLo
    lda clipTop
    sta limLo + 1
    lda clipRight
    sta limHi
    lda clipBottom
    sta limHi + 1
    bra CL
SC: lda #0
    sta limLo
    sta limLo + 1
    ldx numCols
    dex
    stx limHi
    ldx numRows
    dex
    stx limHi + 1
CL: ldx #0                      ; The columns
    jsr clipSpan
    bcs DN
    ldx #1                      ; The rows
    jmp clipSpan
DN: rts
.endproc

; Clips one side of the rectangle: X 0 for its columns, 1 for its rows.
; Works 1-based with the end after the last cell, which is at most 256.
; Column or row 0 is off the screen: a rectangle starting there loses it.
.proc clipSpan
    lda limHi,x
    cmp #$ff
    beq EM                      ; Branch if the screen has no cells
    cmp limLo,x
    bcc EM                      ; Branch if the window is empty
    ; The first cell is the later of the start and the window's first
    lda limLo,x
    inc a
    cmp params,x
    bcs :+
    lda params,x
:   sta spFirst
    ; The end is the earlier of the rectangle's and the window's
    lda limHi,x
    clc
    adc #2
    sta spEnd
    lda #0
    rol a
    sta spEnd + 1
    lda params,x
    clc
    adc params + 2,x            ; Plus the width or height
    tay
    lda #0
    rol a
    cmp spEnd + 1
    bcc :+                      ; Branch if the rectangle's is earlier
    bne CN
    cpy spEnd
    bcs CN
:   sty spEnd
    sta spEnd + 1
CN: lda spEnd                   ; The count is the end less the first
    sec
    sbc spFirst
    sta rCount,x
    lda spEnd + 1
    sbc #0
    bcc EM                      ; Branch if the end is before the first
    lda rCount,x
    beq EM
    lda spFirst
    sec
    sbc params,x
    sta rSkip,x
    ldy spFirst
    dey
    sty rFirst,x
    clc
    rts
EM: sec
    rts
.endproc

; Calls the routine at A/X once for each row of the clipped rectangle,
; with its first cell's screen RAM address in ptr1 and colour RAM address
; in ptr3 (cellAddr)
.proc eachRow
    sta rowVec
    stx rowVec + 1
    lda rFirst + 1
    sta rowY
    lda rCount + 1
    sta rowsLeft
L:  ldx rFirst
    ldy rowY
    jsr cellAddr
    jsr CL
    inc rowY
    dec rowsLeft
    bne L
    rts
CL: jmp (rowVec)
.endproc

; Fills a row's cells with fillVal (eachRow)
.proc fillRow
    ldx #ptr1
    jsr setDst
    lda fillVal
    sta dmaSrc
    lda #DMA_FILL
    ldx rCount
    jmp dmaRun
.endproc

; Gives a row's cells colVal (eachRow), keeping blink, reverse and
; underline. Changes Z.
.proc colorRow
    ldx rCount
:   nop
    lda (ptr3),z
    and #$b0
    ora colVal
    nop
    sta (ptr3),z
    inz
    dex
    bne :-
    rts
.endproc

; Makes colVal the colour in A: 0-15, or 16-31 for 0-15 with bold, as
; Screen's SetTextColor takes it. A colour over 31 is taken modulo 32.
.proc setColor
    tax
    and #$0f
    sta colVal
    txa
    and #$10
    beq :+                      ; Branch if not 16-31
    lda #$40
    tsb colVal                  ; Bold
:   rts
.endproc

; Copies the 32-bit address in zero page at X to the DMA job's destination
; (setDst) or source (setSrc). dmaDst follows dmaSrc (dma.s).
setDst:
    ldy #4
    .byte $2c                   ; Skips the next LDY (BIT absolute)
setSrc:
    ldy #0
.proc setAddr
:   lda 0,x
    sta dmaSrc,y
    inx
    iny
    tya
    and #3
    bne :-
    rts
.endproc
