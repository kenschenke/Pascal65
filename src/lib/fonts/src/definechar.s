;
; definechar.s
; Ken Schenke (kenschenke@gmail.com)
;
; DefineChar for the Fonts library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"
.include "fonts.inc"

.p4510

.export defineChar

.import readCharptr, charRoom, addr, room

.bss

code: .res 2                    ; The character, then its offset

.code

; Procedure DefineChar(code : Word; Var bitmap : CharBitmap)
;
; Writes bitmap's 8 bytes to character code of the charset in use. It
; does nothing for a code over 511 or a charset that isn't in RAM, or if
; the character's bytes would run past the free memory (charRoom).
.proc defineChar
    lda #0
    jsr rtLibLoadParam
    sta code
    stx code+1
    lda #1
    jsr rtLibLoadParam
    ; A library's Var parameter is the address of the variable's slot,
    ; which holds the array's address. Its data follows its header.
    sta ptr3
    stx ptr3+1
    ldy #1
    lda (ptr3),y
    tax
    dey
    lda (ptr3),y
    sta ptr3
    stx ptr3+1

    lda code+1
    cmp #MAX_CODE_HI
    bcs DN                      ; Over 511
    ; The character's offset in the charset: code times 8
    ldx #3
:   asl code
    rol code+1
    dex
    bne :-
    jsr readCharptr
    jsr charRoom
    ; Its last byte must be in room: offset + 8 <= room
    clc
    lda code
    adc #CHAR_SIZE
    sta tmp1
    lda code+1
    adc #0
    cmp room+1
    bcc OK
    bne DN
    lda room
    cmp tmp1
    bcc DN
    ; ptr1/ptr2, 32 bits: the charset's address plus the offset
OK: clc
    lda addr
    adc code
    sta ptr1
    lda addr+1
    adc code+1
    sta ptr1+1
    lda addr+2
    adc #0
    sta ptr2
    lda #0
    sta ptr2+1
    ldy #ARRAY_HEADER
    ldz #0
:   lda (ptr3),y
    nop                         ; 32-bit pointer
    sta (ptr1),z
    iny
    inz
    cpz #CHAR_SIZE
    bne :-
DN: ldz #0
    rts
.endproc
