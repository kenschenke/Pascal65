;
; copyrom.s
; Ken Schenke (kenschenke@gmail.com)
;
; CopyRomCharset for the Fonts library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"
.include "fonts.inc"

.p4510

.export copyRomCharset

.import charRoom, romFont, romMid, romHigh, addr, room

DMALISTLO = $d705               ; Starts an enhanced job
DMALISTHI = $d701
DMALISTBANK = $d702
DMALISTMB = $d704

; The job: an enhanced job in the F018B format. Both ends are in chip RAM,
; the first megabyte, so it needs no megabyte options.
L_OPTS = 0                      ; $0B (F018B), $00 (end of options)
L_CMD = 2
L_COUNT = 3
L_SRC = 5
L_DST = 8
L_SUB = 11
L_MOD = 12
L_SIZE = 14

DMA_COPY = $00

.bss

dmaList: .res L_SIZE

.rodata

listAddr: .addr dmaList

.code

; Procedure CopyRomCharset(address : Cardinal)
;
; Copies the ROM font SelectRomFont chose last (C until then), both cases,
; to address: 4096 bytes, or as many as charRoom allows. An address that
; isn't RAM a font may be in copies nothing.
.proc copyRomCharset
    lda #0
    jsr rtLibLoadParam
    sta addr
    stx addr+1
    lda sreg
    sta addr+2
    lda sreg+1
    sta addr+3
    jsr charRoom
    lda room
    ora room+1
    beq DN

    lda #$0b
    sta dmaList+L_OPTS
    lda #0
    sta dmaList+L_OPTS+1
    sta dmaList+L_CMD           ; DMA_COPY
    sta dmaList+L_SUB
    sta dmaList+L_MOD
    sta dmaList+L_MOD+1
    sta dmaList+L_SRC
    lda room
    sta dmaList+L_COUNT
    lda room+1
    sta dmaList+L_COUNT+1
    ldx romFont
    lda romMid,x
    sta dmaList+L_SRC+1
    lda romHigh,x
    sta dmaList+L_SRC+2
    lda addr
    sta dmaList+L_DST
    lda addr+1
    sta dmaList+L_DST+1
    lda addr+2
    sta dmaList+L_DST+2

    lda #0
    sta DMALISTBANK             ; The list is in the library, in bank 0
    sta DMALISTMB
    lda listAddr+1
    sta DMALISTHI
    lda listAddr
    sta DMALISTLO               ; Runs the job
DN: ldz #0
    rts
.endproc
