;
; fill.s
; Ken Schenke (kenschenke@gmail.com)
;
; Clears a page for the TextMode library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Each fill is one enhanced DMA job (started at $D705) in the F018B format,
; with the destination's megabyte as an option, so it reaches colour RAM at
; $FF80000. A page's screen RAM is in chip RAM, the first megabyte.

.include "runtime.inc"
.include "textmode.inc"

.p4510

.export fillPage, fillCount, fillScr, fillCol

DMALISTLO = $d705               ; Starts an enhanced job
DMALISTHI = $d701
DMALISTBANK = $d702
DMALISTMB = $d704

; The job list's layout
L_OPTS = 0                      ; $0B, $81 mb, $00
L_DSTMB = 2
L_CMD = 4
L_COUNT = 5
L_SRC = 7
L_DST = 10
L_SUB = 13
L_MOD = 14
L_SIZE = 16

DMA_FILL = $03
SPACE = $20                     ; A space's screen code

.bss

fillCount: .res 2               ; The bytes to clear
fillScr: .res 4                 ; The page's screen RAM
fillCol: .res 2                 ; The page's colour RAM offset, after fillScr
dmaList: .res L_SIZE

.rodata

listAddr: .addr dmaList

.code

; Clears fillCount characters of the page at fillScr and fillCol: spaces,
; in the KERNAL editor's colour, as CHROUT $93 clears.
.proc fillPage
    lda #SPACE
    sta dmaList+L_SRC
    lda fillScr
    sta dmaList+L_DST
    lda fillScr+1
    sta dmaList+L_DST+1
    lda fillScr+2
    sta dmaList+L_DST+2
    lda #0
    sta dmaList+L_DSTMB
    jsr runFill

    lda EDCOLOR
    sta dmaList+L_SRC
    lda fillCol
    sta dmaList+L_DST
    lda fillCol+1
    sta dmaList+L_DST+1
    lda #COLRAM_BANK
    sta dmaList+L_DST+2
    lda #COLRAM_MB
    sta dmaList+L_DSTMB
    ; Falls through
.endproc

; Runs the fill in dmaList: the fill byte, the destination and its
; megabyte set, the rest set here
.proc runFill
    lda #$0b
    sta dmaList+L_OPTS
    lda #$81
    sta dmaList+L_OPTS+1
    lda #0
    sta dmaList+L_DSTMB+1       ; The end of the options
    sta dmaList+L_SRC+1
    sta dmaList+L_SRC+2
    sta dmaList+L_SUB
    sta dmaList+L_MOD
    sta dmaList+L_MOD+1
    lda #DMA_FILL
    sta dmaList+L_CMD
    lda fillCount
    sta dmaList+L_COUNT
    lda fillCount+1
    sta dmaList+L_COUNT+1

    lda #0
    sta DMALISTBANK             ; The list is in the library, in bank 0
    sta DMALISTMB
    lda listAddr+1
    sta DMALISTHI
    lda listAddr
    sta DMALISTLO               ; Runs the job
    rts
.endproc
