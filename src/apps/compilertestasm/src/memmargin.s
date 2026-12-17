;
; memmargin.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The memory check (plans/compilermem.md, phase 2). runCompiler calls
; marginStart as each compile begins and marginCheck after each of its
; stages. A compile whose peak span (HEAPSTATS) leaves less than
; MEMMARGIN bytes of the heap's capacity fails the tests, so a change that
; costs the compiler memory is caught where it is made, not when a large
; program no longer compiles. The message names the stage and the bytes
; that were left.
;
; Set 9 (MEMSTATS) measures instead: memStage starts the peaks again at
; each stage, and a compile there may run out of memory.

.ifndef MEMSTATS

.include "cbm_kernal.inc"
.include "zeropage.inc"
.include "asmlib.inc"

.export marginStart, marginCheck

.import failTests

; The heap's capacity: its three banks, up to each one's MAT top
CAPACITY = ($1F6FA - $12000) + ($4FFFA - $42000) + ($5EFFA - $50000)

; The least a compile may leave. telnet leaves the least (10169 bytes at
; phase 1's measurements).
.ifndef MEMMARGIN
MEMMARGIN = 8192
.endif

.bss

stage: .res 1
numBuf: .res 12

.data

strLow1: .byte 13, "Low memory after ", 0
strLow2: .byte ": ", 0
strLow3: .byte " bytes free, ", 0
strLow4: .byte " needed", 13, 0

.code

; This routine starts a compile: the peaks start from now
.proc marginStart
    jmp resetHeapPeak
.endproc

; This routine checks the peak span of the compile so far, after the
; stage whose letter is in A. If it leaves less than MEMMARGIN bytes free
; it prints them and fails the tests.
.proc marginCheck
    sta stage
    jsr getHeapStats
    sta ptr1
    stx ptr1+1
    ; intOp1/intOp2 = CAPACITY - peakSpan
    sec
    ldy #HEAPSTATS::peakSpan
    lda #<CAPACITY
    sbc (ptr1),y
    sta intOp1
    iny
    lda #>CAPACITY
    sbc (ptr1),y
    sta intOp1+1
    iny
    lda #^CAPACITY
    sbc (ptr1),y
    sta intOp2
    lda #0
    sta intOp2+1
    bcs :+
    sta intOp1                  ; the span is past the capacity: none
    sta intOp1+1
    sta intOp2
    bra FL
:
    ; Compare it with MEMMARGIN
    lda intOp1
    cmp #<MEMMARGIN
    lda intOp1+1
    sbc #>MEMMARGIN
    lda intOp2
    sbc #^MEMMARGIN
    bcc FL
    rts

FL: lda #<strLow1
    ldx #>strLow1
    jsr print
    lda stage
    jsr CHROUT
    lda #<strLow2
    ldx #>strLow2
    jsr print
    jsr printNum
    lda #<strLow3
    ldx #>strLow3
    jsr print
    lda #<MEMMARGIN
    sta intOp1
    lda #>MEMMARGIN
    sta intOp1+1
    lda #^MEMMARGIN
    sta intOp2
    lda #0
    sta intOp2+1
    jsr printNum
    lda #<strLow4
    ldx #>strLow4
    jsr print
    jmp failTests
.endproc

; This routine prints intOp1/intOp2 in decimal
.proc printNum
    ldx #11
    lda #0
:   sta numBuf,x
    dex
    bpl :-
    lda #<numBuf
    ldx #>numBuf
    jsr writeInt32
    lda #<numBuf
    ldx #>numBuf
    ; Fall through
.endproc

; This routine prints the null-terminated string at A/X
.proc print
    sta ptr2
    stx ptr2+1
    ldy #0
:   lda (ptr2),y
    beq :+
    jsr CHROUT
    iny
    bne :-
:   rts
.endproc

.endif
