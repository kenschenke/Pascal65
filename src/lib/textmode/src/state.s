;
; state.s
; Ken Schenke (kenschenke@gmail.com)
;
; Init and cleanup for the TextMode library, and the state it keeps
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Init saves the VIC-IV's layout registers and the KERNAL editor's window
; and cursor, and cleanup puts them back if the library changed them, so a
; program ends, normally or with a runtime error, on the KERNAL's screen as
; the editor left it: SetTextSize draws elsewhere (PAGE0_SCR), so nothing
; on the KERNAL's screen is lost, a runtime error's message included.
; Cleanup writes VICCTRL3 first: that write is hot and sets the VIC-IV's
; registers from the VIC-II's and VIC-III's, then the rest are put back over
; them. A hot write also resets CHARPTR, which is kept as it is, so the
; Fonts library's cleanup can run before or after this one.

.include "runtime.inc"
.include "libshared.inc"
.include "textmode.inc"

.p4510

.export initTextMode, cleanupTextMode, readScroll
.export saveCharptr, restoreCharptr
.export changed, sized, fitX, fitY, baseX, baseY, initYScl
.export page0Scr, page0Col, page1Ready

.rodata

; The registers cleanup puts back, as offsets from $D000, VICCTRL3 first
regs:
    .byte <VICCTRL3
    .byte <TEXTXPOS, <TEXTXPOS+1, <TEXTYPOS, <TEXTYPOS+1
    .byte <LINESTEP, <LINESTEP+1, <CHRXSCL
YSCL_IDX = * - regs
    .byte <CHRYSCL, <CHRCOUNT
    .byte <SCRNPTR, <SCRNPTR+1, <SCRNPTR+2, <SCRNPTRMB
    .byte <COLPTR, <COLPTR+1, <DISPROWS
NUM_REGS = * - regs

; The editor's variables SetTextSize sets, which cleanup puts back
edVars: .byte WINBOTTOM, WINTOP, WINLEFT, WINRIGHT, CURROW, CURCOL
NUM_ED = * - edVars

.bss

saved: .res NUM_REGS            ; The registers, in the order of regs
initYScl = saved + YSCL_IDX           ; CHRYSCL as init found it
savedEd: .res NUM_ED            ; The editor's variables
changed: .res 1                 ; Non-zero once a register was changed
sized: .res 1                   ; Non-zero once SetTextSize set the editor's
fitX: .res 1                    ; CHRXSCL for the size, at scale 1
fitY: .res 1                    ; CHRYSCL for the size, at scale 1
baseX: .res 2                   ; TEXTXPOS for the size, with no fine scroll
baseY: .res 2                   ; TEXTYPOS for the size, with no fine scroll
page0Scr: .res 4                ; Page 0's screen RAM
page0Col: .res 2                ; Page 0's colour RAM offset
page1Ready: .res 1              ; Non-zero once page 1 is cleared for the size
charSave: .res 3                ; CHARPTR, kept over a hot write

.code

; The loader zeros the library's BSS, but a program run again from memory
; finds it as the last run left it.
.proc initTextMode
    ldx #NUM_REGS - 1
:   ldy regs,x
    lda $d000,y
    sta saved,x
    dex
    bpl :-
    ldx #NUM_ED - 1
:   ldy edVars,x
    lda a:$0000,y
    sta savedEd,x
    dex
    bpl :-
    lda #0
    sta changed
    sta sized
    sta page1Ready
    lda CHRXSCL
    sta fitX
    lda CHRYSCL
    sta fitY
    jsr readScroll

    ; Page 0 is the screen shown
    ldx #2
:   lda SCRNPTR,x
    sta page0Scr,x
    dex
    bpl :-
    lda SCRNPTRMB
    and #$0f
    sta page0Scr+3
    lda COLPTR
    sta page0Col
    lda COLPTR+1
    sta page0Col+1

    ; The shared library area: write its header if it has none, and trust
    ; nothing a crashed program left in this library's parts
    lda LS_SIG
    cmp #LS_SIG1
    bne HD
    lda LS_SIG+1
    cmp #LS_SIG2
    bne HD
    lda LS_VERSION
    cmp #LS_VERSION_CUR
    beq OW
HD: lda #LS_SIG1
    sta LS_SIG
    lda #LS_SIG2
    sta LS_SIG+1
    lda #LS_VERSION_CUR
    sta LS_VERSION
    bne FR                      ; Always: no owner
OW: lda LS_OWNER12000
    cmp #LS_OWNER_TEXTMODE
    bne TM
FR: lda #LS_OWNER_NONE
    sta LS_OWNER12000
TM: lda #0
    sta LS_TM_FLAGS
    sta LS_TM_PAGE
    rts
.endproc

; Puts back the layout and the editor's window and cursor, if the library
; changed them, and gives up the draw page and the $12000 block.
.proc cleanupTextMode
    lda #0
    sta LS_TM_FLAGS
    sta LS_TM_PAGE
    lda LS_OWNER12000
    cmp #LS_OWNER_TEXTMODE
    bne :+
    lda #LS_OWNER_NONE
    sta LS_OWNER12000
:   lda changed
    beq DN
    jsr saveCharptr
    ldx #0
:   ldy regs,x
    lda saved,x
    sta $d000,y                 ; VICCTRL3 first
    inx
    cpx #NUM_REGS
    bne :-
    jsr restoreCharptr
    lda sized
    beq CL
    ldx #NUM_ED - 1
:   ldy edVars,x
    lda savedEd,x
    sta a:$0000,y
    dex
    bpl :-
CL: lda #0
    sta changed
    sta sized
    sta page1Ready
DN: rts
.endproc

; Reads TEXTXPOS and TEXTYPOS, 12 bits each, into baseX and baseY
.proc readScroll
    lda TEXTXPOS
    sta baseX
    lda TEXTXPOS+1
    and #$0f
    sta baseX+1
    lda TEXTYPOS
    sta baseY
    lda TEXTYPOS+1
    and #$0f
    sta baseY+1
    rts
.endproc

.proc saveCharptr
    ldx #2
:   lda CHARPTR,x
    sta charSave,x
    dex
    bpl :-
    rts
.endproc

.proc restoreCharptr
    ldx #2
:   lda charSave,x
    sta CHARPTR,x
    dex
    bpl :-
    rts
.endproc
