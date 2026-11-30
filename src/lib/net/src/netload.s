;
; netload.s
;
; NetLoad and the library's init for the Net library
;
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"
.include "cbm_kernal.inc"
.include "c64.inc"

.p4510

.export netInit, netLoad, netLoaded

.import netInstallTramp, trFilename
.importzp TR_FILENAME_LEN

NET_LFN = 13
NET_SA = 13
; The image may fill $2000-$7FFF in bank 4, and must hold the jump table
MAX_IMAGE_HI = $60
MIN_IMAGE_HI = $01
; The unit tried when eth.bin isn't on the program's own
FALLBACK_UNIT = 8

.bss

netLoaded: .res 1       ; non-zero once eth.bin is in bank 4
device: .res 1          ; the unit it's read from

.code

; The library's init: the trampoline goes below $2000
.proc netInit
    lda #0
    sta netLoaded
    jmp netInstallTramp
.endproc

; Function NetLoad : Boolean
;
; Reads eth.bin into $42000 from the unit the program came from or, if it
; isn't there, from unit 8: a program the IDE runs from a work disk finds
; it on the system disk. It returns false if the file is missing, too
; short or too long, or doesn't start with a JMP.
.proc netLoad
    lda #0
    sta netLoaded
    lda DEVNUM
    bne :+
    lda #FALLBACK_UNIT
:   sta device
    jsr loadFrom
    lda netLoaded
    bne DN
    lda device
    cmp #FALLBACK_UNIT
    beq DN
    lda #FALLBACK_UNIT
    sta device
    jsr loadFrom
DN: lda #0
    sta sreg
    sta sreg+1
    tax
    lda netLoaded
    jmp rtLibReturnValue
.endproc

; This routine reads eth.bin from unit device into $42000, one byte at a
; time: KERNAL LOAD into another bank isn't reliable from a running program
; (MEGA65 notes). It sets netLoaded if the image is good.
.proc loadFrom
    ; ptr1/ptr2 are a 32-bit pointer to $0042000
    lda #0
    sta ptr1
    sta ptr2+1
    lda #$20
    sta ptr1+1
    lda #$04
    sta ptr2
    ; intOp1 counts the bytes
    lda #0
    sta intOp1
    sta intOp1+1

    lda #TR_FILENAME_LEN
    ldx #<trFilename
    ldy #>trFilename
    jsr SETNAM
    lda #NET_LFN
    ldx device
    ldy #NET_SA
    jsr SETLFS
    jsr OPEN
    bcs FL
    ldx #NET_LFN
    jsr CHKIN
    bcs CL

RD: jsr CHRIN
    ldz #0
    nop                     ; 32-bit pointer
    sta (ptr1),z
    inw ptr1
    inw intOp1
    jsr READST
    bne ST
    lda intOp1+1
    cmp #MAX_IMAGE_HI
    bcc RD
    bra CL                  ; too long

ST: and #$bf                ; anything but EOF is an error
    bne CL
    lda intOp1+1            ; at least the jump table
    cmp #MIN_IMAGE_HI
    bcc CL
    lda #0                  ; it starts with a JMP
    sta ptr1
    lda #$20
    sta ptr1+1
    ldz #0
    nop
    lda (ptr1),z
    cmp #$4c
    bne CL
    inc netLoaded

CL: jsr CLRCHN
    lda #NET_LFN
    jsr CLOSE

FL: ldz #0
    rts
.endproc
