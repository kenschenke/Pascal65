;
; covsave.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Coverage build support for editortest (see cov/mkcov.py).
;
; The coverage map is COVSIZE bytes at COVMAP, at the top of the overlay
; space, above the instrumented overlay and its screens window
; (cov/editorcov.cfg ends the window at COVMAP) and below asmlib. Both are
; given with -D. Loading the overlay or edscreens doesn't write the map:
; each file ends where its memory area does. covInit
; fills it with $80 (a probe shifts its byte right). covSave writes it to
; the disk as "editor.cov".

.include "cbm_kernal.inc"
.include "c64.inc"
.include "asmlib.inc"
.include "zeropage.inc"
.include "editoroverlay.inc"

.export covInit, covSave

; The program and its BSS must end below the overlay, and the map below
; asmlib
.import __BSS_RUN__, __BSS_SIZE__
.assert __BSS_RUN__ + __BSS_SIZE__ <= EDITOR_BASE, error, "program too big"
.assert COVMAP >= EDITOR_BASE, error, "COVMAP is below the overlay"
.assert COVMAP + COVSIZE <= $9000, error, "COVMAP overlaps asmlib"
.assert COVSIZE <= 256, error, "covInit fills at most a page"

.data

fname: .byte "editor.cov"
fnameEnd:

.code

.proc covInit
    lda #$80
    ldx #0
L1: sta ::COVMAP,x
    inx
    cpx #<::COVSIZE         ; 0 for a full page
    bne L1
    rts
.endproc

.proc covSave
    lda #fnameEnd-fname
    ldx #<fname
    ldy #>fname
    jsr SETNAM
    lda #1
    ldx workDevice
    ldy #0
    jsr SETLFS
    lda #<COVMAP
    sta ptr1
    lda #>COVMAP
    sta ptr1+1
    lda #ptr1
    ldx #<(COVMAP + COVSIZE)
    ldy #>(COVMAP + COVSIZE)
    jmp SAVE
.endproc
