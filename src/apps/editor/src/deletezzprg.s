;
; deletezzprg.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; deletezzPrg routine

.include "asmlib.inc"
.include "zeropage.inc"

.export deleteZzprg

.bss

name: .res 2

.data

filename: .asciiz "zzprg.prg"
; The program's overlays, if it has any (plans/overlays.md)
ovlFilename: .asciiz "zzprg.ovl"

.code

; This routine deletes the last program run, zzprg.prg, and its overlay
; file, zzprg.ovl, if they exist
.proc deleteZzprg
    lda #<filename
    ldx #>filename
    jsr deleteIfExists
    lda #<ovlFilename
    ldx #>ovlFilename
    ; Fall through
.endproc

; This routine deletes the file named at A/X if it exists
.proc deleteIfExists
    ; See if the file exists
    sta name
    stx name+1
    ldy #0
    ldz #0
    jsr doesFileExist
    bne L1
    rts

    ; Delete the file
L1: lda name
    sta ptr1
    lda name+1
    sta ptr1+1
    lda #0
    sta ptr1+2
    sta ptr1+3
    jmp scratchFile
.endproc
