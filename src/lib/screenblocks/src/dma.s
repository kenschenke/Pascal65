;
; dma.s
; Ken Schenke (kenschenke@gmail.com)
;
; DMA jobs for the ScreenBlocks library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Each job is an enhanced job (started at $D705) in the F018B format, with
; the source's and destination's megabytes as options, so it reaches screen
; RAM in bank 4 and colour RAM at $FF80000 as well as the program's heap.
; A job is one row: no job steps across a rectangle (plans/screenlib.md,
; "DMA").

.include "runtime.inc"

.p4510

.include "blocks.inc"

.export dmaRun, dmaSrc, dmaDst

DMALISTLO = $d705               ; Starts an enhanced job
DMALISTHI = $d701
DMALISTBANK = $d702
DMALISTMB = $d704

; The job list's layout
L_OPTS = 0                      ; $0B, $80 mb, $81 mb, $00
L_SRCMB = 2
L_DSTMB = 4
L_CMD = 6
L_COUNT = 7
L_SRC = 9
L_DST = 12
L_SUB = 15
L_MOD = 16
L_SIZE = 18

.bss

dmaSrc: .res 4                  ; The source's address, or the fill byte
dmaDst: .res 4                  ; The destination's address
dmaList: .res L_SIZE

.rodata

listAddr: .addr dmaList

.code

; Puts a 28-bit address into the job: the low 20 bits in the job's three
; bytes and bits 20-27 in its megabyte option
.macro splitAddr addr, field, mb
    lda addr
    sta dmaList+field
    lda addr+1
    sta dmaList+field+1
    lda addr+2
    and #$0f
    sta dmaList+field+2
    lda addr+3
    asl a
    asl a
    asl a
    asl a
    sta dmaList+mb
    lda addr+2
    lsr a
    lsr a
    lsr a
    lsr a
    ora dmaList+mb
    sta dmaList+mb
.endmacro

; Runs a job: the command (DMA_COPY or DMA_FILL) in A and the count
; (1-255) in X, from dmaSrc to dmaDst. A fill writes dmaSrc's low byte.
; A, X and Y are changed.
.proc dmaRun
    sta dmaList+L_CMD
    stx dmaList+L_COUNT
    ldx #0
    stx dmaList+L_COUNT+1
    stx dmaList+L_SUB
    stx dmaList+L_MOD
    stx dmaList+L_MOD+1
    stx dmaList+L_OPTS+5        ; The end of the options
    lda #$0b                    ; The F018B format
    sta dmaList+L_OPTS
    lda #$80                    ; The source's megabyte
    sta dmaList+L_OPTS+1
    lda #$81                    ; The destination's megabyte
    sta dmaList+L_OPTS+3
    splitAddr dmaSrc, L_SRC, L_SRCMB
    splitAddr dmaDst, L_DST, L_DSTMB
    stx DMALISTBANK             ; The list is in the library, in bank 0
    stx DMALISTMB
    lda listAddr+1
    sta DMALISTHI
    lda listAddr
    sta DMALISTLO               ; Runs the job
    rts
.endproc
