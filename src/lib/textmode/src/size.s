;
; size.s
; Ken Schenke (kenschenke@gmail.com)
;
; Text sizes, scaling and fine scroll for the TextMode library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; A size fills the 640x400 pixels of the KERNAL's text display. A column is
; 8 character pixels, each 120 / CHRXSCL pixels wide with H640 on, so
; CHRXSCL is 1.5 times the columns (rounded up, so the last column isn't
; cut). A row is 16 rasters, or 8 with V400, so up to 25 rows are 16
; rasters and up to 50 are 8, from the top. The emulator ignores CHRYSCL;
; how a MEGA65 shows SetCharScale's yScale is still to be seen
; (plans/screenlib.md, "Still to check on a MEGA65").

.include "runtime.inc"
.include "libshared.inc"
.include "textmode.inc"

.p4510

.export setTextSize, setCharScale, setFineScroll

.import changed, sized, fitX, fitY, baseX, baseY, page0Scr, page0Col
.import page1Ready, readScroll, saveCharptr, restoreCharptr, initYScl
.import fillPage, fillCount, fillScr, fillCol

.bss

cols: .res 1
rows: .res 1
scaleX: .res 1
scaleY: .res 1

.rodata

; Page 0 after SetTextSize
page0: .byte <PAGE0_SCR, >PAGE0_SCR, ^PAGE0_SCR, 0
    .word PAGE0_COL

.code

; Procedure SetTextSize(cols, rows : Byte)
;
; Shows cols columns and rows rows of characters, cleared, as page 0 at
; PAGE0_SCR, with no scale or fine scroll, and draws on it. The KERNAL
; editor's window becomes the whole size, so Screen's routines draw
; anywhere on it, and its cursor goes to the top left. A size of 0, more
; than MAX_COLS columns, MAX_ROWS rows or MAX_CELLS characters does nothing.
.proc setTextSize
    lda #0
    jsr rtLibLoadParam
    sta cols
    lda #1
    jsr rtLibLoadParam
    sta rows
    lda cols
    lbeq DN
    cmp #MAX_COLS + 1
    lbcs DN
    lda rows
    lbeq DN
    cmp #MAX_ROWS + 1
    lbcs DN

    ; The characters, with the multiplier
    lda cols
    sta MULTINA
    lda rows
    sta MULTINB
    lda #0
    ldx #2
:   sta MULTINA+1,x
    sta MULTINB+1,x
    dex
    bpl :-
    lda MULTOUT
    sta fillCount
    lda MULTOUT+1
    sta fillCount+1
    cmp #>MAX_CELLS             ; MAX_CELLS' low byte is 0
    bcc OK
    lbne DN
    lda fillCount
    lbne DN

    ; H640 and V400 by the rows: a hot write, which resets the VIC-IV's
    ; registers (CHARPTR too, which is kept)
OK: jsr saveCharptr
    lda VICCTRL3
    and #<~V400
    ora #H640
    ldx rows
    cpx #V400_ROWS + 1
    bcc :+
    ora #V400
:   sta VICCTRL3
    jsr restoreCharptr
    jsr readScroll              ; As the hot write set them
    lda initYScl                ; The rows' height as init found it,
    sta CHRYSCL                 ; whatever scale was set since
    sta fitY

    lda cols
    sta CHRCOUNT
    sta LINESTEP
    lda #0
    sta LINESTEP+1
    ; CHRXSCL is cols + (cols + 1) / 2: at most 170 + 85
    lda cols
    inc a
    lsr a
    clc
    adc cols
    sta CHRXSCL
    sta fitX
    ldx rows
    dex
    stx DISPROWS

    ; Page 0, shown and drawn on
    ldx #5
:   lda page0,x
    sta page0Scr,x              ; page0Col follows page0Scr
    sta fillScr,x               ; fillCol follows fillScr
    dex
    bpl :-
    lda page0
    sta SCRNPTR
    lda page0+1
    sta SCRNPTR+1
    lda page0+2
    sta SCRNPTR+2
    lda SCRNPTRMB
    and #$c0                    ; Its megabyte and CHRCOUNT's bits 8-9 are 0
    sta SCRNPTRMB
    lda page0+4
    sta COLPTR
    lda page0+5
    sta COLPTR+1
    lda #0
    sta LS_TM_FLAGS
    sta LS_TM_PAGE
    sta page1Ready
    jsr fillPage

    ; The editor's window is the whole size, its cursor at the top left
    ldx rows
    dex
    stx WINBOTTOM
    ldx cols
    dex
    stx WINRIGHT
    lda #0
    sta WINTOP
    sta WINLEFT
    sta CURROW
    sta CURCOL

    lda #1
    sta changed
    sta sized
DN: ldz #0
    rts
.endproc

; Procedure SetCharScale(xScale, yScale : Byte)
;
; Makes the characters xScale times as wide and yScale times as tall as the
; size (SetTextSize, or the KERNAL's mode) shows them, from the top left:
; the rest of the size is past the border. A scale of 0 does nothing. The
; width is CHRXSCL, as fine as it goes (1 at most); the height is CHRYSCL,
; at most 255.
.proc setCharScale
    lda #0
    jsr rtLibLoadParam
    sta scaleX
    lda #1
    jsr rtLibLoadParam
    sta scaleY
    lda scaleX
    beq DN
    lda scaleY
    beq DN

    ; CHRXSCL is fitX / xScale, at least 1
    ldx #0
    lda fitX
    sec
:   cmp scaleX
    bcc :+
    sbc scaleX
    inx
    bra :-
:   txa
    bne :+
    inc a
:   sta CHRXSCL

    ; CHRYSCL is (fitY + 1) * yScale - 1, at most 255
    lda fitY
    clc
    adc #1
    sta MULTINA
    lda #0
    adc #0
    sta MULTINA+1
    lda scaleY
    sta MULTINB
    lda #0
    sta MULTINA+2
    sta MULTINA+3
    sta MULTINB+1
    sta MULTINB+2
    sta MULTINB+3
    lda MULTOUT+2
    bne MX
    lda MULTOUT+1
    beq LO
    cmp #1
    bne MX
    lda MULTOUT                 ; 256 less 1 is 255
    beq LO
MX: lda #0                      ; Past 256: 0 less 1 is 255
    bra SB
LO: lda MULTOUT
SB: sec
    sbc #1
    sta CHRYSCL

    lda #1
    sta changed
DN: ldz #0
    rts
.endproc

; Procedure SetFineScroll(x, y : Byte)
;
; Moves the characters x pixels right and y rasters down from where the
; size puts them (TEXTXPOS, TEXTYPOS). The border covers what passes it.
.proc setFineScroll
    lda #0
    jsr rtLibLoadParam
    clc
    adc baseX
    sta TEXTXPOS
    lda TEXTXPOS+1
    and #$f0                    ; SPRTILEN
    sta tmp1
    lda baseX+1
    adc #0
    and #$0f
    ora tmp1
    sta TEXTXPOS+1

    lda #1
    jsr rtLibLoadParam
    clc
    adc baseY
    sta TEXTYPOS
    lda TEXTYPOS+1
    and #$f0                    ; SPRTILEN
    sta tmp1
    lda baseY+1
    adc #0
    and #$0f
    ora tmp1
    sta TEXTYPOS+1

    lda #1
    sta changed
    ldz #0
    rts
.endproc
