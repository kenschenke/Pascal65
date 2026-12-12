;
; read.s
; Ken Schenke (kenschenke@gmail.com)
;
; Reading the screen: GetChar, GetCharRaw and GetColor
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; A cell is read anywhere on the screen, not only in the window. A cell off
; the screen (row or column 0, or past the last) reads as 0. The cursor is
; taken off first, so a cell under it reads as it is, not reversed.

.include "runtime.inc"

.p4510

.export getChar, getCharRaw, getColor

.import syncLayout, cellAddr, numCols, numRows
.import hideCursor, showCursor, retByte

READ_RAW = 0                    ; The screen code
READ_CHAR = 1                   ; The screen code as PETSCII
READ_COLOR = 2                  ; The colour, 0-31

.code

; Each entry skips the next one's LDA with a BIT absolute
getCharRaw:
    lda #READ_RAW
    .byte $2c
getChar:
    lda #READ_CHAR
    .byte $2c
getColor:
    lda #READ_COLOR
    ; Fall through to readCell

; Returns the cell at the column and row in the first two parameters
; (1-based) as a Byte, read as A says (READ_*)
.proc readCell
    pha
    jsr syncLayout
    lda #0                      ; Get the first parameter (column)
    jsr rtLibLoadParam
    sta tmp1
    lda #1                      ; Get the second parameter (row)
    jsr rtLibLoadParam
    tay
    ldx tmp1
    lda #0                      ; A cell off the screen reads as 0
    dey
    cpy numRows
    bcs DN                      ; Branch if row 0 or past the last
    dex
    cpx numCols
    bcs DN                      ; Branch if column 0 or past the last
    jsr hideCursor
    jsr cellAddr
    pla
    pha
    cmp #READ_COLOR
    bne SC
    nop
    lda (ptr3),z
    sta tmp1
    and #$0f                    ; The low nibble is the colour
    bit tmp1
    bvc SH                      ; Branch if not bold
    ora #$10                    ; Bold is colours 16-31, as ESC S makes it
    bra SH
SC: tax
    nop
    lda (ptr1),z
    cpx #READ_CHAR
    bne SH
    jsr toPetscii
SH: jsr showCursor
DN: plx
    jmp retByte
.endproc

; Converts the screen code in A to PETSCII, the reverse of toScreenCode
; (util.s), without the reverse bit: a character drawn with SetReverse or
; DrawChar reads back as the character drawn.
.proc toPetscii
    and #$7f
    cmp #$20
    bcs :+
    ora #$40                    ; $00-$1F are $40-$5F
    rts
:   cmp #$40
    bcc DN                      ; $20-$3F are the same
    cmp #$60
    bcs :+
    ora #$80                    ; $40-$5F are $C0-$DF
    rts
:   adc #$3f                    ; $60-$7F are $A0-$BF (the carry is set)
DN: rts
.endproc
