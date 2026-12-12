;
; tramp.s
;
; The far-call trampoline for the Net library
;
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Mega-IP (eth.bin) runs from bank 4 at $42000, assembled for $2000. A call
; into it maps $2000-$7FFF to $42000-$47FFF, which hides the program, the
; runtime and this library. So the code that maps it in and out runs from
; TRAMP, below $2000: netInit copies it there. $1600-$1EFF is the program's
; (prgChain.s). The chain loader and its name end below $1800, the exit stub
; and the chain loader are only written once the program has ended, and
; RTERR_RECORD is at $1EFA. The shared library area (libshared.inc) is
; below it, at $1D00-$1DFF.
;
; The KERNAL's SYS map is MAPLO $E000 (offset 0, $2000-$7FFF enabled) and
; MAPHI $8300 ($E000-$FFFF from $30000). A compiled program never changes
; it, so the trampoline maps $2000-$7FFF to offset $40000, keeping MAPHI,
; and puts the SYS map back after the call.
;
; Interrupts are off for the whole call: the runtime's IRQ handler and any
; library callback are in $2000-$7FFF. Mega-IP only uses php/sei/plp, so it
; never turns them back on.
;
; Mega-IP writes $45-$48 (FAR_PEEK_Y, FAR_POKE_Y) and $FB-$FE (its ring
; buffer pointer). $45-$48 are in the runtime's FPBASE, so the trampoline
; saves and restores both.

.p4510

.include "libshared.inc"

.export netInstallTramp, netFarCall
.export trA, trX, trY, trZ, trP, trFilename
.exportzp TR_FILENAME_LEN

TRAMP = NET_TRAMP

.code

; This routine copies the trampoline to TRAMP
.proc netInstallTramp
    ldx #0
:   lda trampImage,x
    sta TRAMP,x
    inx
    cpx #TRAMP_LEN
    bne :-
    rts
.endproc

; This routine calls the Mega-IP routine at A/X, as bank 4 sees it ($2xxx to
; $7xxx), with its registers from trA to trZ. Its registers come back there,
; and its flags in trP.
.proc netFarCall
    sta trCall+1
    stx trCall+2
    jmp tramp
.endproc

.rodata

trampImage:

.org TRAMP

tramp:
    php
    sei
    phz
    ldx #3
:   lda $45,x
    pha
    lda $fb,x
    pha
    dex
    bpl :-
    ; $2000-$7FFF from $40000, MAPHI as the KERNAL has it
    lda #$00
    ldx #$e4
    ldy #$00
    ldz #$83
    map
    eom
    lda trZ
    taz
    ldy trY
    ldx trX
    lda trA
trCall:
    jsr $2000
    sta trA
    stx trX
    sty trY
    stz trZ
    php
    pla
    sta trP
    ; The SYS map back
    lda #$00
    ldx #$e0
    ldy #$00
    ldz #$83
    map
    eom
    ldx #0
:   pla
    sta $fb,x
    pla
    sta $45,x
    inx
    cpx #4
    bne :-
    plz
    plp
    rts

trA: .byte 0
trX: .byte 0
trY: .byte 0
trZ: .byte 0
trP: .byte 0
; SETNAM needs the name's address in X/Y, which a v2 library can't take
; from its own code, so the name is here
trFilename: .byte "eth.bin,p,r"
TR_FILENAME_LEN = * - trFilename

trampEnd:

.reloc

TRAMP_LEN = trampEnd - tramp
.assert TRAMP_LEN <= 250, error, "Trampoline too long"
.assert TRAMP + TRAMP_LEN <= $1EFA, error, "Trampoline runs into RTERR_RECORD"
