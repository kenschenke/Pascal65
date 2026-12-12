;
; loadcharset.s
; Ken Schenke (kenschenke@gmail.com)
;
; LoadCharset for the Fonts library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"
.include "cbm_kernal.inc"
.include "c64.inc"
.include "fonts.inc"

.p4510
.macpack longbranch

.export loadCharset

.import readCharptr, charRoom, addr, room

; The runtime's files use logical files 1 to 10 and secondary addresses 2
; to 11, its command channel 15, and the Net library 13.
FONTS_LFN = 12
FONTS_SA = 12
DEFAULT_UNIT = 8                ; If the program's unit isn't known
ST_EOF = $40                    ; READST: the end of the file

.bss

loaded: .res 1                  ; The result
byte: .res 1                    ; The byte read
status: .res 1                  ; READST after it

.code

; Function LoadCharset(filename : String) : Boolean
;
; Reads the file into the charset in use, from its start, a byte at a time
; (KERNAL LOAD into another bank isn't reliable from a running program),
; from the unit the program came from. The file is the glyphs alone, with
; no load address, of any type. It returns false, and the charset may be
; partly loaded, if the charset isn't in RAM, the file can't be read or
; it's longer than the room there is (charRoom: 4096 bytes at most).
.proc loadCharset
    lda #0
    sta loaded
    jsr rtLibLoadParam
    sta ptr3
    stx ptr3+1
    jsr readCharptr
    jsr charRoom
    lda room
    ora room+1
    jeq DN
    ldy #0
    lda (ptr3),y                ; The name's length
    jeq DN
    sta tmp4
    ; ptr1/ptr2, 32 bits: the charset
    lda addr
    sta ptr1
    lda addr+1
    sta ptr1+1
    lda addr+2
    sta ptr2
    lda #0
    sta ptr2+1
    sta intOp1                  ; intOp1 counts the bytes
    sta intOp1+1

    ; The name follows its length byte
    clc
    lda ptr3
    adc #1
    tax
    lda ptr3+1
    adc #0
    tay
    lda tmp4                    ; The length
    jsr SETNAM
    lda #FONTS_LFN
    ldx DEVNUM
    bne :+
    ldx #DEFAULT_UNIT
:   ldy #FONTS_SA
    jsr SETLFS
    jsr OPEN
    bcs DN
    ldx #FONTS_LFN
    jsr CHKIN
    bcs CL

RD: jsr CHRIN
    sta byte
    jsr READST
    sta status
    and #<~ST_EOF
    bne CL                      ; An error: the file is missing, say
    lda intOp1
    cmp room
    bne :+
    lda intOp1+1
    cmp room+1
    beq CL                      ; Too long
:   lda byte
    ldz #0
    nop                         ; 32-bit pointer
    sta (ptr1),z
    inc ptr1
    bne :+
    inc ptr1+1
    bne :+
    inc ptr2
:   inw intOp1
    lda status
    and #ST_EOF
    beq RD
    inc loaded                  ; Read whole

CL: jsr CLRCHN
    lda #FONTS_LFN
    jsr CLOSE

DN: lda #0
    sta sreg
    sta sreg+1
    tax
    ldz #0
    lda loaded
    jmp rtLibReturnValue
.endproc
