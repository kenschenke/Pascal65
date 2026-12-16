;
; memstats.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The heap measurements (plans/compilermem.md), built with MEMSTATS (the
; Makefile's memstats target). runCompiler calls memStart as a compile
; begins and memStage after each of its stages, and memWrite once it is
; done. Each stage's entry is its letter and the heap's statistics
; (HEAPSTATS) when it ended: what is allocated then and the peaks during
; the stage. Each compile's record is written to a SEQ file of its own,
; "ms00" for the first, then "ms01" and on:
;
;   16 bytes   the source's name, zero-padded
;   1 byte     the number of entries
;   17 bytes   each entry: the stage's letter, then its HEAPSTATS
;
; (A file appended to with ",a" was left unclosed by the MEGA65's DOS.)
; memstats.py prints them. A compile that runs out of memory gets an
; entry '!' (memFail) when it fails, and its record is written then.

.ifdef MEMSTATS

.include "cbm_kernal.inc"
.include "zeropage.inc"
.include "asmlib.inc"

.export memStart, memStage, memWrite, memFail

MAX_ENTRIES = 16
ENTRY_SIZE = 1 + .sizeof(HEAPSTATS)
NAME_SIZE = 16
MEMSTATS_LFN = 12
MEMSTATS_SA = 5

.bss

record:
recName: .res NAME_SIZE
recCount: .res 1
recEntries: .res MAX_ENTRIES * ENTRY_SIZE
.data

recording: .byte 0              ; non-zero between memStart and memWrite

; The next record's file: its number is the two digits
fnWrite: .byte "ms00,s,w"
fnWriteEnd:
FN_DIGITS = fnWrite + 2

.code

; This routine starts a compile's record: the name at A/X and an entry
; 'S' for what is allocated before it. The peaks start from now.
.proc memStart
    sta ptr1
    stx ptr1+1
    ldy #0
:   lda (ptr1),y
    sta recName,y
    beq :+
    iny
    cpy #NAME_SIZE - 1
    bne :-
:   lda #0
:   sta recName,y
    iny
    cpy #NAME_SIZE
    bne :-
    sta recCount
    inc a
    sta recording
    jsr resetHeapPeak
    lda #'S'
    ; Fall through
.endproc

; This routine adds an entry for the stage whose letter is in A: the
; heap's statistics now. The peaks start again for the next stage.
.proc memStage
    pha
    lda recording
    bne :+
    pla
    rts
:   lda recCount
    cmp #MAX_ENTRIES
    bcc :+
    pla
    rts
:   lda #<recEntries            ; ptr2 = recEntries + count * ENTRY_SIZE
    sta ptr2
    lda #>recEntries
    sta ptr2+1
    ldy recCount
    beq L2
L1: clc
    lda ptr2
    adc #ENTRY_SIZE
    sta ptr2
    bcc :+
    inc ptr2+1
:   dey
    bne L1
L2: pla
    sta (ptr2),y                ; Y is 0
    jsr getHeapStats
    sta ptr1
    stx ptr1+1
    ldy #0
:   lda (ptr1),y
    iny
    sta (ptr2),y
    cpy #.sizeof(HEAPSTATS)
    bne :-
    inc recCount
    jmp resetHeapPeak
.endproc

; This routine adds an entry '!' for a compile that ended with a runtime
; error, such as running out of memory, and writes its record
.proc memFail
    lda #'!'
    jsr memStage
    ; Fall through
.endproc

; This routine writes the compile's record to the next file and ends it
.proc memWrite
    lda recording
    bne :+
    rts
:   lda #0
    sta recording
    lda #fnWriteEnd - fnWrite
    ldx #<fnWrite
    ldy #>fnWrite
    jsr SETNAM
    jsr CLRCHN                  ; A runtime error can leave a file as output
    lda #MEMSTATS_LFN
    ldx workDevice
    ldy #MEMSTATS_SA            ; One no overlay's file uses (memFail)
    jsr SETLFS
    jsr OPEN
    bcs DN
    ldx #MEMSTATS_LFN
    jsr CHKOUT
    bcs CL
    ; The name, the count and the entries
    lda #<record
    sta ptr1
    lda #>record
    sta ptr1+1
    ldx recCount                ; ptr3 = the record's length
    lda #NAME_SIZE + 1
    sta ptr3
    lda #0
    sta ptr3+1
    cpx #0
    beq WR
:   clc
    lda ptr3
    adc #ENTRY_SIZE
    sta ptr3
    bcc :+
    inc ptr3+1
:   dex
    bne :--
WR: ldy #0
    lda (ptr1),y
    jsr CHROUT
    inc ptr1
    bne :+
    inc ptr1+1
:   lda ptr3
    bne :+
    dec ptr3+1
:   dec ptr3
    lda ptr3
    ora ptr3+1
    bne WR
    jsr CLRCHN
CL: lda #MEMSTATS_LFN
    jsr CLOSE
DN: inc FN_DIGITS+1             ; The next file's number
    lda FN_DIGITS+1
    cmp #'9' + 1
    bne :+
    lda #'0'
    sta FN_DIGITS+1
    inc FN_DIGITS
:   rts
.endproc

.endif
