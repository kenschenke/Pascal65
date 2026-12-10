;
; drawtext.s
; Ken Schenke (kenschenke@gmail.com)
;
; drawChar and drawText
;
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"

.p4510

.export drawChar, drawCharRaw, drawText, drawTextRaw

.import syncLayout, cellAddr, toScreenCode, textColor, attrs
.import clipLeft, clipTop, clipRight, clipBottom
.import hideCursor, showCursor

strPtr = intOp1                 ; The string being drawn

.bss

convert: .res 1                 ; Non-zero to convert PETSCII to screen codes
curCol: .res 1                  ; Column, 0-based once clipped
curRow: .res 1                  ; Row, 0-based once clipped
first: .res 1                   ; Index in the string of the first to draw
count: .res 1                   ; Characters to draw
oneChar: .res 2                 ; drawChar's character, as a string

.rodata

oneCharAddr: .addr oneChar

.code

; This routine draws a character to the screen

.proc drawChar
    lda #1
    bne drawCharX
.endproc

.proc drawCharRaw
    lda #0
    ; Fall through to drawCharX
.endproc

; A : 0 if character is raw screen code
;   : non-0 if character is PETSCII
.proc drawCharX
    sta convert
    lda #2                      ; Get the third parameter (character)
    jsr rtLibLoadParam
    sta oneChar + 1
    lda #1
    sta oneChar
    lda oneCharAddr
    ldx oneCharAddr + 1
    jmp drawStr
.endproc

.proc drawText
    lda #1
    bne drawTextX
.endproc

.proc drawTextRaw
    lda #0
    ; Fall through to drawTextX
.endproc

; This routine draws a string to the screen

; A : 0 if character is raw screen code
;   : non-0 if character is PETSCII
.proc drawTextX
    sta convert
    lda #2                      ; Get the third parameter (string)
    jsr rtLibLoadParam
    ; Fall through to drawStr
.endproc

; Draws the string at A/X at the column and row in the first two
; parameters (1-based), in the text colour. Nothing outside the window (the
; KERNAL editor's, cut to the screen) is written: a row of 0 or outside it
; draws nothing, the characters left of it are skipped (column 0 is left of
; the screen), and the string stops at its right edge. Colour RAM gets the
; text colour with SetAttributes' attributes.
.proc drawStr
    sta strPtr
    stx strPtr + 1
    lda #0                      ; Get the first parameter (column)
    jsr rtLibLoadParam
    sta curCol
    lda #1                      ; Get the second parameter (row)
    jsr rtLibLoadParam
    sta curRow
    jsr syncLayout

    ldx curRow
    beq DN                      ; Branch if row 0
    dex
    cpx clipTop
    bcc DN                      ; Branch if above the window
    cpx clipBottom
    beq :+
    bcs DN                      ; Branch if below the window
:   stx curRow

    lda curCol
    beq LF                      ; Column 0 is left of the window
    dec a
    cmp clipLeft
    bcc LF                      ; Branch if left of the window
    cmp clipRight
    beq :+
    bcs DN                      ; Branch if right of the window
:   sta curCol
    lda #1                      ; Start with the first character
    bne ST
DN: rts
LF: lda clipLeft                ; Start at the window's left edge
    cmp clipRight
    beq :+
    bcs DN                      ; Branch if the window is empty
:   clc
    adc #2
    bcs DN
    sec
    sbc curCol                  ; The character that lands there
    ldx clipLeft
    stx curCol
ST: sta first

    ldy #0
    lda (strPtr),y              ; Length of string
    sec
    sbc first
    bcc DN                      ; Branch if nothing left to draw
    inc a
    sta count                   ; Characters from first to the end
    lda clipRight
    sec
    sbc curCol
    inc a                       ; Columns from the column to the right edge
    cmp count
    bcs :+
    sta count                   ; Stop at the right edge

:   jsr hideCursor
    ldx curCol
    ldy curRow
    jsr cellAddr
    ldy first
LP: lda (strPtr),y
    ldx convert
    beq :+
    jsr toScreenCode
:   nop
    sta (ptr1),z
    lda textColor
    ora attrs
    nop
    sta (ptr3),z
    iny
    inz
    dec count
    bne LP
    ldz #0
    jmp showCursor
.endproc
