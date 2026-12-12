;
; layout.s
; Ken Schenke (kenschenke@gmail.com)
;
; The screen's layout, read from the VIC-IV, and cell addresses
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; No routine knows a mode by name. syncLayout reads where screen and colour
; RAM are, the bytes per row and the size from the VIC-IV's registers, so
; the library follows whatever the KERNAL (or a program) set. While the
; TextMode library has set a draw page (libshared.inc), screen and colour
; RAM are the draw page's, which needn't be the page shown.

.include "runtime.inc"
.include "libshared.inc"

.p4510

.export syncLayout, cellAddr, numCols, numRows
.export clipLeft, clipTop, clipRight, clipBottom

; The KERNAL editor's window: absolute, 0-based and inclusive
WINBOTTOM = $e4
WINTOP = $e5
WINLEFT = $e6
WINRIGHT = $e7

LINESTEP = $d058                ; Bytes per row, 16 bits
CHRCOUNT = $d05e                ; Characters per row, bits 0-7
SCRNPTR = $d060                 ; Screen RAM, 28 bits ($D063 bits 0-3)
SCRNPTRMB = $d063               ; Bits 4-5 are CHRCOUNT bits 8-9
COLPTR = $d064                  ; Colour RAM offset, 16 bits
DISPROWS = $d07b                ; Rows less one
MULTINA = $d770
MULTINB = $d774
MULTOUT = $d778

.bss

scrBase: .res 4                 ; Screen RAM's address
colBase: .res 4                 ; Colour RAM's address ($FF80000 + COLPTR)
lineStep: .res 2                ; Bytes per row
numCols: .res 1                 ; Columns, at most 255
numRows: .res 1                 ; Rows, at most 255
; The cells a routine may write, 0-based and inclusive: the editor's window
; on the screen. Empty if the left is past the right or the top past the
; bottom.
clipLeft: .res 1
clipTop: .res 1
clipRight: .res 1
clipBottom: .res 1

.code

; Reads the layout from the VIC-IV, and the window from the KERNAL editor
.proc syncLayout
    ldx #2
:   lda SCRNPTR,x
    sta scrBase,x
    dex
    bpl :-
    lda SCRNPTRMB
    tax
    and #$0f
    sta scrBase+3
    txa
    and #$30
    beq C1                      ; Branch if fewer than 256 characters a row
    lda #$ff
    bne C2
C1: lda CHRCOUNT
C2: sta numCols

    lda COLPTR
    sta colBase
    lda COLPTR+1
    sta colBase+1
    lda #$f8
    sta colBase+2
    lda #$0f
    sta colBase+3

    ; The draw page, if TextMode set one: its screen RAM and colour offset
    lda LS_TM_FLAGS
    and #LS_TM_DRAWPAGE
    beq C3
    ldx #3
:   lda LS_TM_SCR,x
    sta scrBase,x
    dex
    bpl :-
    lda LS_TM_COL
    sta colBase
    lda LS_TM_COL+1
    sta colBase+1

C3: lda LINESTEP
    sta lineStep
    lda LINESTEP+1
    sta lineStep+1

    lda DISPROWS
    inc a
    bne :+
    dec a                       ; 256 rows count as 255
:   sta numRows

    ; The window, cut to the screen: the editor keeps its own size, which
    ; a program that sets the registers itself can make larger
    lda WINLEFT
    sta clipLeft
    lda WINTOP
    sta clipTop
    ldx numCols
    dex
    cpx WINRIGHT
    bcc :+
    ldx WINRIGHT
:   stx clipRight
    ldx numRows
    dex
    cpx WINBOTTOM
    bcc :+
    ldx WINBOTTOM
:   stx clipBottom
    rts
.endproc

; Gives a cell's addresses in screen and colour RAM, from the layout
; syncLayout read.
; Column (0-based) in X, row (0-based) in Y
; Screen RAM address returned in ptr1/ptr2 and colour RAM in ptr3/ptr4,
; for 32-bit indirect stores. Z is 0 on return; A, X, Y and intOp32 are
; changed.
.proc cellAddr
    ldz #0
    sty MULTINA
    stz MULTINA+1
    stz MULTINA+2
    stz MULTINA+3
    lda lineStep
    sta MULTINB
    lda lineStep+1
    sta MULTINB+1
    stz MULTINB+2
    stz MULTINB+3

    txa                         ; The column
    ldx #0
    ldy #4
    clc
L1: adc MULTOUT,x               ; Plus row * lineStep
    sta intOp32,x               ; The cell's offset
    lda #0
    inx
    dey                         ; Leaves the carry
    bne L1

    ldx #0
    ldy #4
    clc
L2: lda intOp32,x
    adc scrBase,x
    sta ptr1,x
    inx
    dey                         ; Leaves the carry
    bne L2

    ldx #0
    ldy #4
    clc
L3: lda intOp32,x
    adc colBase,x
    sta ptr3,x
    inx
    dey                         ; Leaves the carry
    bne L3
    rts
.endproc
