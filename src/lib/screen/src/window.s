;
; window.s
; Ken Schenke (kenschenke@gmail.com)
;
; The KERNAL editor's window: Window, FullWindow, ClrEol, InsLine, DelLine
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; A window is the editor's, so Write, the drawing routines and ClearScreen
; share it. Rows and columns are 1-based on the whole screen. The editor
; sets it with ESC B (the bottom right at the cursor) and ESC T (the top
; left), and HOME twice ends it. ClrEol, InsLine and DelLine are its ESC Q,
; ESC I and ESC D, which stay inside the window.

.include "runtime.inc"
.include "cbm_kernal.inc"

.p4510

.export window, fullWindow, clrEol, insLine, delLine, clearScreen
.export initWindow, restoreWindow

.import syncLayout, numCols, numRows, hideCursor, showCursor, plotAbs
.import textColor

CH_ESC = 27
CH_HOME = $13
CH_CLR = $93
COLOR = $f1                     ; The editor's text colour
CURROW = $eb
CURCOL = $ec

.bss

windowSet: .res 1               ; Non-zero once the program set a window
colorSaved: .res 1              ; Non-zero once savedColor is set
savedColor: .res 1              ; COLOR as the program started
col1: .res 1
row1: .res 1
col2: .res 1
row2: .res 1

.code

; Called by init
.proc initWindow
    lda #0
    sta windowSet
    sta colorSaved
    rts
.endproc

; Called by cleanup: ends the program's window, leaving the cursor where
; it is, and puts back the editor's colour
.proc restoreWindow
    lda windowSet
    beq :+
    ldx CURROW
    phx
    ldy CURCOL
    phy
    jsr endWindow
    ply
    plx
    clc
    jsr PLOT                    ; The window is the screen now
:   lda colorSaved
    beq :+
    lda savedColor
    sta COLOR
:   rts
.endproc

; Window(col1, row1, col2, row2). A window that isn't on the screen, or
; whose corners are the wrong way round, is ignored.
.proc window
    ldx #3
:   txa
    pha
    jsr rtLibLoadParam
    plx
    sta col1,x
    dex
    bpl :-
    jsr syncLayout

    lda col1
    beq DN
    cmp col2
    beq :+
    bcs DN                      ; Branch if col1 > col2
:   lda row1
    beq DN
    cmp row2
    beq :+
    bcs DN                      ; Branch if row1 > row2
:   lda numCols
    cmp col2
    bcc DN                      ; Branch if col2 is off the screen
    lda numRows
    cmp row2
    bcc DN                      ; Branch if row2 is off the screen

    jsr hideCursor
    lda #1
    sta windowSet
    jsr endWindow
    ldx row2                    ; The bottom right first: PLOT is relative
    dex                         ; to the window's top left
    ldy col2
    dey
    jsr plotAbs
    lda #$42                    ; ESC B
    jsr escape
    ldx row1
    dex
    ldy col1
    dey
    jsr plotAbs
    lda #$54                    ; ESC T
    jsr escape
    jmp showCursor
DN: rts
.endproc

.proc fullWindow
    jsr hideCursor
    lda #0
    sta windowSet
    jsr endWindow
    jmp showCursor
.endproc

; HOME twice ends the window and leaves the cursor at its top left
.proc endWindow
    lda #CH_HOME
    jsr CHROUT
    jmp CHROUT
.endproc

; The rest clear cells, which take the library's text colour

.proc clearScreen
    jsr setColor
    lda #CH_CLR
    jmp CHROUT
.endproc

.proc clrEol
    lda #$51                    ; ESC Q
    bne colorEscape
.endproc

.proc insLine
    lda #$49                    ; ESC I
    bne colorEscape
.endproc

.proc delLine
    lda #$44                    ; ESC D
    ; Fall through to colorEscape
.endproc

; Writes ESC and the code in A in the library's text colour
.proc colorEscape
    jsr setColor
    ; Fall through to escape
.endproc

; Writes ESC and the code in A
.proc escape
    pha
    lda #CH_ESC
    jsr CHROUT
    pla
    jmp CHROUT
.endproc

; Makes the editor's colour the library's, saving the editor's the first
; time. A is kept.
.proc setColor
    pha
    lda colorSaved
    bne :+
    inc colorSaved
    lda COLOR
    sta savedColor
:   lda textColor
    sta COLOR
    pla
    rts
.endproc
