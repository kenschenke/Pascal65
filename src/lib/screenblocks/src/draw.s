;
; draw.s
; Ken Schenke (kenschenke@gmail.com)
;
; FillRect, ColorRect and DrawBox
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"
.include "blocks.inc"

.p4510

.export fillRect, colorRect, drawBox

.import params, loadParams, clipRect, eachRow, setColor, fillVal
.import fillRowAddr, colorRowAddr, toScreenCode
.import hideCursor, showCursor

.bss

box: .res 4                     ; DrawBox's column, row, width and height
; A piece's column offsets (0, 1, width - 1), then its row offsets (0, 1,
; height - 1)
offs: .res 6
; A piece's widths (1, width - 2), then its heights (1, height - 2)
sizes: .res 4
piece: .res 1                   ; The piece's offset in boxPieces

.rodata

; DrawBox's pieces: indexes in offs for the column and row, in sizes for
; the width and height, and the screen code. The PETSCII corners and
; lines, which are the same in upper and lower case.
boxPieces:
    .byte 0, 3, 0, 2, $70       ; Top left
    .byte 1, 3, 1, 2, $40       ; Top
    .byte 2, 3, 0, 2, $6e       ; Top right
    .byte 0, 4, 0, 3, $5d       ; Left
    .byte 2, 4, 0, 3, $5d       ; Right
    .byte 0, 5, 0, 2, $6d       ; Bottom left
    .byte 1, 5, 1, 2, $40       ; Bottom
    .byte 2, 5, 0, 2, $7d       ; Bottom right
BOX_PIECES_SIZE = * - boxPieces

.code

; FillRect(col, row, width, height, ch): the character (PETSCII), in each
; cell. The colours are left alone.
.proc fillRect
    ldx #5
    jsr loadParams
    lda params + 4
    jsr toScreenCode
    sta fillVal
    lda #0
    jsr clipRect
    bcs DN
    jsr hideCursor
    forRows fillRowAddr
    jmp showCursor
DN: rts
.endproc

; ColorRect(col, row, width, height, color): the colour, in each cell.
; Blink, reverse and underline are kept.
.proc colorRect
    ldx #5
    jsr loadParams
    lda params + 4
    jsr setColor
    lda #0
    jsr clipRect
    bcs DN
    jsr hideCursor
    forRows colorRowAddr
    jmp showCursor
DN: rts
.endproc

; DrawBox(col, row, width, height, color): the rectangle's edges, in the
; colour. A box narrower or shorter than 2 draws nothing. Each piece is
; clipped like a rectangle of its own.
.proc drawBox
    ldx #5
    jsr loadParams
    lda params + 4
    jsr setColor
    ldx #3
:   lda params,x
    sta box,x
    dex
    bpl :-
    ldx box + 2                 ; The width
    cpx #2
    bcc DN
    ldy box + 3                 ; The height
    cpy #2
    bcs BX
DN: rts
BX:
    lda #0
    sta offs
    sta offs + 3
    lda #1
    sta offs + 1
    sta offs + 4
    sta sizes
    sta sizes + 2
    dex
    stx offs + 2                ; Width - 1
    dex
    stx sizes + 1               ; Width - 2
    dey
    sty offs + 5                ; Height - 1
    dey
    sty sizes + 3               ; Height - 2

    jsr hideCursor
    ldx #0
PC: stx piece
    ldy boxPieces,x
    lda box                     ; The column
    clc
    adc offs,y
    bcs NX                      ; Branch if past column 255, off the screen
    sta params
    ldy boxPieces + 1,x
    lda box + 1                 ; The row
    clc
    adc offs,y
    bcs NX
    sta params + 1
    ldy boxPieces + 2,x
    lda sizes,y
    sta params + 2
    ldy boxPieces + 3,x
    lda sizes,y
    sta params + 3
    lda boxPieces + 4,x
    sta fillVal
    lda #0
    jsr clipRect
    bcs NX                      ; Branch if none of it is in the window
    forRows fillRowAddr
    forRows colorRowAddr
NX: lda piece
    clc
    adc #5
    tax
    cpx #BOX_PIECES_SIZE
    bne PC
    jmp showCursor
.endproc
