;
; pages.s
; Ken Schenke (kenschenke@gmail.com)
;
; Pages for the TextMode library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Page 0 is the screen the program started with, or SetTextSize's. Page 1
; is at PAGE1_SCR and PAGE1_COL, in the $12000 block it shares with the
; Graphics library: the shared library area's owner byte says who has it,
; so page 1 is cleared when this library takes the block and once for each
; size. ShowPage moves SCRNPTR and COLPTR, which aren't hot. SetDrawPage
; puts the page's addresses in the shared library area, where Screen's and
; ScreenBlocks' syncLayout read them.

.include "runtime.inc"
.include "libshared.inc"
.include "textmode.inc"

.p4510

.export setDrawPage, showPage

.import changed, page0Scr, page0Col, page1Ready
.import fillPage, fillCount, fillScr, fillCol

.bss

pgScr: .res 4                   ; The page's screen RAM
pgCol: .res 2                   ; The page's colour RAM offset, after pgScr

.rodata

page1: .byte <PAGE1_SCR, >PAGE1_SCR, ^PAGE1_SCR, 0
    .word PAGE1_COL

.code

; Procedure SetDrawPage(page : Byte)
;
; Makes Screen and ScreenBlocks draw and read on page 0 or 1, shown or not.
; Any other page does nothing.
.proc setDrawPage
    lda #0
    jsr rtLibLoadParam
    cmp #2
    bcs DN
    pha
    jsr pageAddr
    pla
    sta LS_TM_PAGE
    ldx #5
:   lda pgScr,x
    sta LS_TM_SCR,x             ; LS_TM_COL follows LS_TM_SCR
    dex
    bpl :-
    lda #LS_TM_DRAWPAGE
    sta LS_TM_FLAGS
DN: ldz #0
    rts
.endproc

; Procedure ShowPage(page : Byte)
;
; Shows page 0 or 1. Any other page does nothing.
.proc showPage
    lda #0
    jsr rtLibLoadParam
    cmp #2
    bcs DN
    jsr pageAddr
    lda pgScr
    sta SCRNPTR
    lda pgScr+1
    sta SCRNPTR+1
    lda pgScr+2
    sta SCRNPTR+2
    lda SCRNPTRMB
    and #$f0
    ora pgScr+3
    sta SCRNPTRMB
    lda pgCol
    sta COLPTR
    lda pgCol+1
    sta COLPTR+1
    lda #1
    sta changed
DN: ldz #0
    rts
.endproc

; Puts page A's (0 or 1) addresses in pgScr and pgCol, taking and clearing
; page 1 if it isn't ready
.proc pageAddr
    cmp #0
    bne P1
    ldx #5
:   lda page0Scr,x              ; page0Col follows page0Scr
    sta pgScr,x
    dex
    bpl :-
    rts

P1: ldx #5
:   lda page1,x
    sta pgScr,x
    dex
    bpl :-
    lda LS_OWNER12000
    cmp #LS_OWNER_TEXTMODE
    bne CL                      ; Another library had the block
    lda page1Ready
    bne DN

    ; The page's bytes: LINESTEP times the rows, at most MAX_CELLS
CL: lda LINESTEP
    sta MULTINA
    lda LINESTEP+1
    sta MULTINA+1
    lda DISPROWS
    clc
    adc #1
    sta MULTINB
    lda #0
    adc #0
    sta MULTINB+1
    lda #0
    sta MULTINA+2
    sta MULTINA+3
    sta MULTINB+2
    sta MULTINB+3
    lda MULTOUT+2
    ora MULTOUT+3
    bne MX
    lda MULTOUT+1
    cmp #>MAX_CELLS             ; MAX_CELLS' low byte is 0
    bcc :+
    bne MX
    lda MULTOUT
    beq :+
MX: lda #<MAX_CELLS
    sta fillCount
    lda #>MAX_CELLS
    sta fillCount+1
    bra FL
:   lda MULTOUT
    sta fillCount
    lda MULTOUT+1
    sta fillCount+1
    ora fillCount
    beq TK                      ; Nothing to clear

FL: ldx #5
:   lda page1,x
    sta fillScr,x               ; fillCol follows fillScr
    dex
    bpl :-
    jsr fillPage
TK: lda #LS_OWNER_TEXTMODE
    sta LS_OWNER12000
    lda #1
    sta page1Ready
DN: rts
.endproc
