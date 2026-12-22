;
; screen.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Screen routines

.include "editor.inc"
.include "zeropage.inc"
.include "cbm_kernal.inc"
.include "4510macros.inc"
.include "asmlib.inc"

.export editorRefreshScreen, editorScroll, renderCursor, editorRowAt
.export petsciiToScreenCode, currentEditorRow, clearScreen
.export editorDrawMessageBar, calcScreenPtr, initScreen, setupScreen
.export resetScreenSettings, calcColorPtr, clearRowColor, setScreenColorToForeground
.export drawRow, highlightRow, isCursorOnHL, statusCols, setScreenMode

.import anyDirtyRows, titleScreen, rowPtrs, pagerows
.import editorDrawBuildLine, buildDirty
.import calcBuildHighlight, hlLine, hlColor
.import screenrows, screencols, statusmsg, statusmsg_dirty, statusbar
.import editorSetAllRowsDirty, colorPtrs, editorHighlightSelection
.import isEditBufActive, getEditBufSyntaxColor, themeColors, closeEditBuf
.import screenMode, ctxPtr

.data

; The status bar's columns (STATUSCOLS) at 80, then at 40. The disk labels
; are diskLabels in editor.s.
statusColSets:
    .byte STATUSCOL_RO, STATUSCOL_DISK, STATUSCOL_X_LABEL, STATUSCOL_Y_LABEL
    .byte 6, 0
    .byte STATUSCOL40_RO, STATUSCOL40_DISK, STATUSCOL40_X_LABEL
    .byte STATUSCOL40_Y_LABEL, 3, 18

; The columns and rows of each mode, indexed by SCREENMODE_*
screenModes:
    .byte DEFAULT_COLS, DEFAULT_ROWS    ; SCREENMODE_80X25
    .byte DEFAULT_COLS, 50              ; SCREENMODE_80X50
    .byte 40, DEFAULT_ROWS              ; SCREENMODE_40X25
.assert * - screenModes = (SCREENMODE_LAST + 1) * 2, error, "a mode is missing"

.bss

statusCols: .tag STATUSCOLS ; The screen's set of statusColSets
screenX: .res 1
screenY: .res 1
intBuf: .res 7
drawLine: .res 2            ; The file's line editorDrawRows is drawing
rowHL: .res 1               ; Non-zero if it is the highlighted line
cursorHL: .res 1            ; Non-zero if the cursor is on it

.code

; Sets up the mode editorRun's EDITORCTX gave (copyThemeColors)
.proc initScreen
    lda screenMode
    ; Fall through to setScreenMode
.endproc

; Sets up the screen for the mode in A (SCREENMODE_*). An unknown mode, from
; a damaged context or state file, is 80 by 25. The mode is kept in
; screenMode and written to the EDITORCTX, so the app has it for the next
; editorRun, whatever way this one returns.
.proc setScreenMode
    cmp #SCREENMODE_LAST+1
    bcc :+
    lda #SCREENMODE_80X25
:   sta screenMode
    ldx ctxPtr
    stx ptr1
    ldx ctxPtr+1
    stx ptr1+1
    ldy #EDITORCTX::screenMode
    sta (ptr1),y
    asl a
    tay
    ldx screenModes,y
    lda screenModes+1,y
    tay
    ; Fall through to setupScreen
.endproc

; Number of columns in X, number of rows in Y
;
; The editor's text takes screenrows rows. Below it are the status bar
; (row screenrows), the build line (screenrows+1, see buildline.s) and the
; message bar (screenrows+2). The directory and file screens lay out the
; whole screen by pagerows, which is two less than the number of rows.
.proc setupScreen
    stx screencols
    sty screenrows
    dec screenrows
    dec screenrows
    lda screenrows
    sta pagerows
    dec screenrows

    ldx screencols
    jsr setupScreenCols

    ; The status bar's columns for the width, and a blank bar, since the
    ; other width's layout puts things elsewhere
    ldy #.sizeof(STATUSCOLS)-1
    lda screencols
    cmp #DEFAULT_COLS
    beq :+
    ldy #.sizeof(STATUSCOLS)*2-1
:   ldx #.sizeof(STATUSCOLS)-1
:   lda statusColSets,y
    sta statusCols,x
    dey
    dex
    bpl :-
    ldx #DEFAULT_COLS-1
    lda #' '
:   sta statusbar,x
    dex
    bpl :-

    ; Initialize rowPtrs
    jsr calcRowPtrs

    ; Initialize color RAM pointers
    jsr calcColorPtrs

    rts
.endproc

.proc calcColorPtrs
    ldy pagerows
    iny
    iny
    sty tmp1        ; tmp1 contains screen rows
    lda #4
    sta tmp2        ; tmp2 contains colorPtrs index
    lda screencols
    sta intOp32     ; intOp32 contains number of screen columns
    lda #0
    sta intOp32+1
    sta intOp32+2
    sta intOp32+3
    sta colorPtrs
    sta colorPtrs+1
    sta intOp1      ; Set colorPtrs[0] and intOp1/2 to $FF80000
    sta intOp1+1
    lda #$f8
    sta intOp2
    sta colorPtrs+2
    lda #$0f
    sta colorPtrs+3
    sta intOp2+1
L1: dec tmp1
    beq :+
    neg
    neg
    lda intOp1
    clc
    neg
    neg
    adc intOp32
    neg
    neg
    sta intOp1
    lda intOp1
    ldx tmp2
    sta colorPtrs,x
    inx
    lda intOp1+1
    sta colorPtrs,x
    inx
    lda intOp2
    sta colorPtrs,x
    inx
    lda intOp2+1
    sta colorPtrs,x
    inx
    stx tmp2
    bne L1
:   rts
.endproc

.proc calcRowPtrs
    ; Force screen memory to be at $800 if 25 rows
    lda screenrows
    cmp #DEFAULT_ROWS+1
    bcs :+
    lda #8
    sta $d061
    sta intOp1+1
    sta rowPtrs+1
    lda #0
    sta $d060
    sta $d062
    sta intOp1
    sta intOp2
    sta intOp2+1
    sta rowPtrs
    sta rowPtrs+2
    sta rowPtrs+3
    lda $d063
    and #$0
    sta $d063
    bra L1
    ; 50 rows - screen RAM is at $40800
:   lda #$00
    sta $d060
    sta intOp1
    sta rowPtrs
    lda #$08
    sta $d061
    sta intOp1+1
    sta rowPtrs+1
    lda #$04
    sta $d062
    sta intOp2
    sta rowPtrs+2
    lda $d063
    and #$f0
    sta $d063
    lda #0
    sta intOp2+1
    sta rowPtrs+3
L1: lda screencols
    sta intOp32     ; intOp32 contains number of screen columns
    lda #0
    sta intOp32+1
    sta intOp32+2
    sta intOp32+3
    ldy pagerows
    iny
    iny
    sty tmp1        ; tmp1 contains screen rows
    lda #4
    sta tmp2        ; tmp2 contains colorPtrs index
L2: dec tmp1
    beq :+
    neg
    neg
    lda intOp1
    clc
    neg
    neg
    adc intOp32
    neg
    neg
    sta intOp1
    lda intOp1
    ldx tmp2
    sta rowPtrs,x
    inx
    lda intOp1+1
    sta rowPtrs,x
    inx
    lda intOp2
    sta rowPtrs,x
    inx
    lda intOp2+1
    sta rowPtrs,x
    inx
    stx tmp2
    bne L2
:   rts
.endproc

; This routine calculates the X and Y coordinate in screen memory into ptr4
; Y contains zero-based row
.proc calcScreenPtr
    ; Multiply y * 4
    tya
    asl a
    asl a
    tay
    lda rowPtrs,y
    sta ptr4
    lda rowPtrs+1,y
    sta ptr4+1
    lda rowPtrs+2,y
    sta ptr4+2
    lda rowPtrs+3,y
    sta ptr4+3
    rts
.endproc

; Zero-based row passed in Y, starting column in X
; Note: tmp1 is destroyed
.proc clearRow
    stx tmp1            ; The colors start at the column too
    phy
    jsr calcScreenPtr
    txa
    taz
    lda #' '
:   nop
    sta (ptr4),z
    inz
    cpz screencols
    bcc :-

    ply
    jsr calcColorPtr
    ldz tmp1
    ldx #SYNTAXHL_FOREGROUND
    lda themeColors,x
:   nop
    sta (ptr1),z
    inz
    cpz screencols
    bcc :-

DN: rts
.endproc

; Clears the screen. The build line is drawn again by the next
; editorRefreshScreen.
.proc clearScreen
    lda #1
    sta buildDirty
    lda #CH_CLRSCR
    jsr CHROUT

    rts
.endproc

; This routine sets the foreground color for the entire screen to the foreground color.
.proc setScreenColorToForeground
    lda #0
    sta tmp1

    lda pagerows
    ; Every row: pagerows is two less
    clc
    adc #2
    sta tmp2

    ; Loop through the screen rows
L1: ldy tmp1
    jsr calcColorPtr
    jsr clearRowColor
    inc tmp1
    lda tmp1
    cmp tmp2
    bne L1

    rts
.endproc

; Zero-based row in Y
; Column in X
; Length in A
; Text buffer in ptr1
; Syntax highlight buffer in ptr2
; C flag is set if row is to be reversed
; Note: ptr4 is destroyed as well as tmp1, tmp2, tmp3, and tmp4
.proc drawRow
    phy                 ; save row on stack
    pha                 ; Save length on stack
    sta tmp1            ; length in tmp1
    stx tmp4            ; starting column in tmp4
    lda #0
    bcc :+
    lda #1
:   sta tmp2
    jsr calcScreenPtr
    lda #0
    sta tmp3            ; caller's buffer offset in tmp3
L1: ldz tmp3
    nop
    lda (ptr1),z        ; load current character from buffer
    jsr petsciiToScreenCode
    ldx tmp2            ; reverse?
    beq :+              ; skip if not
    ora #$80            ; reverse character
:   ldz tmp4
    nop
    sta (ptr4),z        ; draw on screen
    inc tmp3
    inc tmp4
    dec tmp1
    bne L1

    ; Fill in syntax highlighting
    pla                 ; pop length off stack
    sta tmp1            ; and put it in tmp1
    ply
    jsr calcColorPtr
    ldq ptr2
    jsr isQZero
    bne :+
    jsr clearRowColor
    rts
    ; Loop through the characters
:   ldz #0
L2: nop
    lda (ptr2),z
    tax
    lda themeColors,x
L3: nop
    sta (ptr1),z
    inz
    cpz tmp1
    bne L2
    rts
.endproc

; This routine assumes that ptr1 points to the start of the row's color buffer
; and screencols contains the number of columns on the screen.
.proc clearRowColor
    ldx #SYNTAXHL_FOREGROUND
    lda themeColors,x
    ldz #0
L1: nop
    sta (ptr1),z
    inz
    cpz screencols
    bne L1
    rts
.endproc

.proc editorRefreshScreen
    jsr calcBuildHighlight
    ldq currentFile
    jsr isQZero
    beq :+
    jsr editorScroll

:   lda anyDirtyRows
    beq :+
    jsr editorDrawRows
    jsr editorHighlightSelection
    sta anyDirtyRows

    ; Check if a file is currently open
:   ldq currentFile
    jsr isQZero
    beq :+
    sec
    jsr renderCursor

:   jsr editorDrawMessageBar
    jsr editorDrawBuildLine
    jsr editorDrawStatusBar
    rts
.endproc

.proc editorScroll
    ; Skip if currentFile is null
    ldq currentFile
    jsr isQZero
    bne :+
    rts

:   lda #0
    sta tmp1                ; tmp1 will be non-zero if the screen needs to scroll

    ; Copy cy to intOp1
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z             ; Copy cy to intOp1
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1

    ; Check if the cursor is above the top of the screen
    ldz #EDITFILE::rowOff
    nop
    lda (currentFile),z             ; Copy rowOff to intOp2
    sta intOp2
    inz
    nop
    lda (currentFile),z
    sta intOp2+1
    jsr ltInt16                     ; Is cy < rowOff?
    beq :+                          ; Branch if not
    ldz #EDITFILE::rowOff
    lda intOp1
    nop
    sta (currentFile),z             ; Copy cy to rowOff
    inz
    lda intOp1+1
    nop
    sta (currentFile),z
    lda #1
    sta tmp1

:   ; Check if the cursor is below the bottom of the screen
    ldz #EDITFILE::rowOff           ; Copy rowOff + screenrows to intOp2
    nop
    lda (currentFile),z
    clc
    adc screenrows
    sta intOp2
    inz
    nop
    lda (currentFile),z
    adc #0
    sta intOp2+1
    jsr geInt16                     ; Is cy >= rowOff + screenrows?
    beq :+                          ; Branch if not
    ; Set rowOff = cy - screenrows + 1
    lda screenrows
    sta intOp2
    lda #0
    sta intOp2+1
    dew intOp2
    jsr subInt16
    ldz #EDITFILE::rowOff
    lda intOp1
    nop
    sta (currentFile),z
    lda intOp1+1
    inz
    nop
    sta (currentFile),z
    lda #1
    sta tmp1

:   lda tmp1                        ; Did the screen need to scroll?
    beq :+
    jsr editorSetAllRowsDirty
:   ; fall through to editorHScroll
.endproc

; Scrolls the text sideways so that the cursor's column is on the screen.
; Past the screen's edge, colOff moves HSCROLL_STEP further, so the next
; characters typed don't scroll again, but never further than the cursor
; can go (MAX_LINE_LENGTH, after a full line's last character). Before
; the left edge, it moves HSCROLL_STEP further back, to 0 at the least.
;
; The edit buffer's row is drawn from the buffer (renderBuffer), and the
; line itself is stale until the buffer is closed. When colOff changes,
; the buffer is closed and every row is drawn again from the file. The
; next key that edits the line opens the buffer again.
;
; A colOff past the most it can be (a line scrolled at 40 columns, then
; the screen made 80 wide) is taken as that most, so it is brought back.
.proc editorHScroll
    ; The most colOff can be in tmp4
    lda #MAX_LINE_LENGTH+1
    sec
    sbc screencols
    bcs :+
    lda #0
:   sta tmp4
    ldz #EDITFILE::colOff
    nop
    lda (currentFile),z
    sta tmp2                        ; colOff in tmp2
    cmp tmp4
    bcc :+
    lda tmp4                        ; At most tmp4
:   sta tmp1                        ; The colOff to scroll from in tmp1
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    sta tmp3                        ; cx in tmp3
    cmp tmp1
    bcs RT                          ; Branch if cx >= colOff
    ; Left of the screen: colOff = cx - HSCROLL_STEP, or 0
    sec
    sbc #HSCROLL_STEP
    bcs ST
    lda #0
    bra ST
RT: lda tmp1
    clc
    adc screencols
    cmp tmp3
    beq :+                          ; Branch if cx = colOff + screencols
    bcc :+                          ; Branch if cx > colOff + screencols
    lda tmp1                        ; On the screen: colOff, kept in range
    bra ST
    ; Right of the screen
:   ; colOff = cx - screencols + 1 + HSCROLL_STEP, but at most tmp4.
    ; cx is at least screencols here, so this doesn't go below 0.
    lda tmp3
    clc
    adc #1+HSCROLL_STEP
    sec
    sbc screencols
    cmp tmp4
    bcc ST
    lda tmp4
ST: cmp tmp2
    beq DN                          ; Branch if colOff didn't change
    ldz #EDITFILE::colOff
    nop
    sta (currentFile),z
    jsr closeEditBuf                ; Does nothing if no buffer is open
    jsr editorSetAllRowsDirty
DN: rts
.endproc

.proc editorDrawStatusBar
    ldq currentFile
    jsr isQZero
    beq L1

    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    clc
    adc #1
    sta intOp1
    lda #0
    sta intOp1+1
    lda #<intBuf
    ldx #>intBuf
    jsr writeInt16

    ; The column, padded to three digits and a space
    ldx statusCols+STATUSCOLS::xLabel
    inx
    inx
    ldy #0
:   lda intBuf,y
    beq :+
    sta statusbar,x
    inx
    iny
    bne :-
:   lda #' '
:   cpy #4
    bcs :+
    sta statusbar,x
    inx
    iny
    bne :-
:

    ldz #EDITFILE::cy+1
    nop
    lda (currentFile),z
    tax
    dez
    nop
    lda (currentFile),z
    clc
    adc #1
    bcc :+
    inx
:   sta intOp1
    stx intOp1+1
    lda #<intBuf
    ldx #>intBuf
    jsr writeInt16

    ; The row, padded to five digits, the last column
    ldx statusCols+STATUSCOLS::yLabel
    inx
    inx
    ldy #0
:   lda intBuf,y
    beq :+
    sta statusbar,x
    inx
    iny
    bne :-
:   lda #' '
:   cpy #5
    bcs L1
    sta statusbar,x
    inx
    iny
    bne :-

L1: ; Set ptr2 to null
    lda #0
    tax
    tay
    taz
    stq ptr2

    ldy screenrows
    ldx #0
    lda #<statusbar
    sta ptr1
    lda #>statusbar
    sta ptr1+1
    lda #0
    sta ptr1+2
    sta ptr1+3
    lda screencols
    sec
    jsr drawRow
    rts
.endproc

.proc editorDrawMessageBar
    lda statusmsg_dirty
    bne :+
    rts
    ; Set ptr2 to null
:   lda #0
    tax
    tay
    taz
    stq ptr2
    ; The status message's length, cut at the screen's width
    ldx #0
:   lda statusmsg,x
    beq :+
    inx
    cpx screencols
    bne :-
:   ldy screenrows          ; Draw the message bar at the bottom of the screen
    iny
    iny
    lda #<statusmsg
    sta ptr1
    lda #>statusmsg
    sta ptr1+1
    lda #0
    sta ptr1+2
    sta ptr1+3
    txa                     ; Copy length to A
    pha                     ; Save length on CPU stack
    beq :+                  ; drawRow would draw 256 for 0
    ldx #0
    clc
    jsr drawRow
:   lda #0
    sta statusmsg_dirty

    plx                     ; Pop length to X
    ldy screenrows
    iny
    iny
    jsr clearRow            ; Clear the row from the last of the status msg

    rts
.endproc

.proc editorDrawRows
    ; Is there a file currently open?
    ldq currentFile
    jsr isQZero
    bne :+              ; Branch if a file is open
    jmp editorDrawTitleScreen

:   ldz #EDITFILE::rowOff+1
    nop
    lda (currentFile),z
    tax
    dez
    nop
    lda (currentFile),z
    sta drawLine
    stx drawLine+1
    jsr editorRowAt     ; Find the row at the row offset (top visible row)

    lda #0
    sta rowHL
    sta screenY         ; Current screen row
    ; Clear ptr3 (next line)
    tax
    tay
    taz
    stq ptr3

    ; If the row is null, clear the screen row and be done
    ldq ptr2
    jsr isQZero
    bne L1
    jmp NX

    ; Step through the lines
L1: lda screenY
    cmp screenrows      ; Have we drawn all the screen rows?
    bne :+              ; Branch if so
    jmp DN

    ; If ptr2 is null that means all the lines in file have been
    ; rendered but there are still visible rows on the screen.
    ; Those rows need to be cleared.
:   ldq ptr2
    jsr isQZero         ; Is ptr2 null?
    bne L2              ; Branch if not
    lda #0
    sta screenX
    jmp NX

    ; Copy the next row pointer to ptr3
L2: ldz #EDITLINE::next
    neg
    neg
    nop
    lda (ptr2),z
    stq ptr3

    lda #0
    sta screenX         ; Starting column

    ldz #EDITLINE::dirty
    nop
    lda (ptr2),z        ; Is the row dirty?
    bne :+              ; Branch if not
    jmp MV

    ; Row is dirty and needs to be rendered. Is it the highlighted line?
:   lda drawLine
    cmp hlLine
    bne :+
    lda drawLine+1
    cmp hlLine+1
    bne :+
    inc rowHL
:   ldz #EDITLINE::buffer
    neg
    neg
    nop
    lda (ptr2),z
    jsr isQZero
    lbeq L3

    ldz #EDITFILE::colOff
    nop
    lda (currentFile),z
    sta intOp32
    lda #0
    sta intOp32+1
    sta intOp32+2
    sta intOp32+3
    ldz #EDITLINE::buffer
    neg
    neg
    nop
    lda (ptr2),z
    clc
    adcq intOp32
    stq ptr4            ; Store buffer pointer in ptr4

    ; Calculate the number of chars to render
    ldz #EDITFILE::colOff
    nop
    lda (currentFile),z
    sta tmp3
    ldz #EDITLINE::length
    nop
    lda (ptr2),z
    beq L3              ; Skip drawing if line length is zero
    cmp tmp3
    bcc L3              ; Line ends before the first visible column
    beq L3
    sec
    sbc tmp3
    cmp screencols
    bcc :+
    lda screencols
:
    sta screenX

    ; Copy ptr4 to ptr1
    ldq ptr4
    stq ptr1
    ; Fill in ptr2: the line's colors from colOff too, or none
    ldq ptr2
    jsr pushQ
    ldz #EDITFILE::colOff
    nop
    lda (currentFile),z
    sta intOp32
    lda #0
    sta intOp32+1
    sta intOp32+2
    sta intOp32+3
    ldz #EDITLINE::syntaxHL
    neg
    neg
    nop
    lda (ptr2),z
    jsr isQZero
    beq :+
    clc
    adcq intOp32
:   stq ptr2
    ldx #0
    ldy screenY
    lda screenX
    clc
    jsr drawRow
    jsr popQ
    stq ptr2

    ; Clear the dirty flag for the current row
L3: ldz #EDITLINE::dirty
    lda #0
    nop
    sta (ptr2),z

NX: ldx screenX
    ldy screenY
    jsr clearRow        ; Clear the row from the last column
    lda rowHL
    beq MV
    ldy screenY
    jsr highlightRow
    ; Move to the next line
MV: ldq ptr3
    stq ptr2
    inc screenY
    inc drawLine
    bne :+
    inc drawLine+1
:   lda #0
    sta rowHL
    jmp L1

DN: rts
.endproc

; Draws screen row Y reversed in hlColor (the build's highlighted line),
; every column. The text drawn in it shows in the screen's background
; color.
; Note: ptr1 and ptr4 are destroyed
.proc highlightRow
    phy
    jsr calcScreenPtr
    ldz #0
:   nop
    lda (ptr4),z
    ora #$80
    nop
    sta (ptr4),z
    inz
    cpz screencols
    bne :-
    ply
    jsr calcColorPtr
    lda hlColor
    ldz #0
:   nop
    sta (ptr1),z
    inz
    cpz screencols
    bne :-
    rts
.endproc

; Sets cursorHL, and A, to 1 if the cursor is on the highlighted line,
; or 0 if not
.proc isCursorOnHL
    ldx #0
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    cmp hlLine
    bne :+
    inz
    nop
    lda (currentFile),z
    cmp hlLine+1
    bne :+
    inx
:   stx cursorHL
    txa
    rts
.endproc

.proc editorDrawTitleScreen
    ldq titleScreen
    stq ptr1            ; Store pointer to title file in ptr1
    ; Calculate first line position to center contents vertically
    lda screenrows
    sta intOp1
    lsr intOp1          ; Divide screen rows by 2
    ldz #EDITFILE::numLines
    nop
    lda (ptr1),z
    sta intOp2          ; Put number of title screen rows in intOp2
    lsr intOp2          ; Divide title screen rows by 2
    jsr subInt16        ; screenrows / 2 - titlerows / 2
    lda intOp1
    sta screenY         ; starting row
    dec screenY         ; zero-based
    ; Start at first line of title screen
    ldz #EDITFILE::firstLine
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr2            ; current line in ptr2
L1: ldz #EDITLINE::buffer
    neg
    neg
    nop
    lda (ptr2),z
    beq L2              ; Skip if the line is blank
    stq ptr1            ; line buffer in ptr1
    ldq ptr2
    jsr pushQ
    ldz #EDITLINE::length
    nop
    lda (ptr2),z
    sta tmp2            ; length
    lsr a               ; divide by 2
    sta tmp1            ; store line length / 2 in tmp1
    ; Set ptr2 to null
    lda #0
    tax
    tay
    taz
    stq ptr2
    lda screencols
    lsr a
    sec
    sbc tmp1
    tax                 ; starting column
    lda tmp2            ; line length
    ldy screenY
    clc
    jsr drawRow
    jsr popQ
    stq ptr2
    ; Go to the line in the title screen
L2: inc screenY
    ldz #EDITLINE::next
    neg
    neg
    nop
    lda (ptr2),z
    stq ptr2
    jsr isQZero
    bne L1
    rts
.endproc

.proc currentEditorRow
    ldz #EDITFILE::cy+1
    nop
    lda (currentFile),z
    tax
    dez
    nop
    lda (currentFile),z
    ; fall through to editorRowAt
.endproc

; This routine walks through the lines in the current file
; and finds the line number in A/X.
;
; Returns - ptr2 contains pointer to desired EDITLINE structure
.proc editorRowAt
    sta intOp2          ; Store desired row in intOp2
    stx intOp2+1

    lda #0
    sta intOp1          ; Start at row 1
    sta intOp1+1

    ; Start at the first row
    ldz #EDITFILE::firstLine
    neg
    neg
    nop
    lda (currentFile),z
    ; Store the first line in ptr2
    stq ptr2

    ; Loop through the lines
L1: jsr eqInt16         ; Is this the line we are looking for?
    bne DN              ; Branch if so.

    ; If ptr2 is NULL then jump out
    ldq ptr2
    jsr isQZero
    beq DN

    ; Update ptr2 to the next line
    ldz #EDITLINE::next
    neg
    neg
    nop
    lda (ptr2),z
    stq ptr2

    ; Increment the line number
    inw intOp1
    jmp L1

DN: rts
.endproc

.proc petsciiToScreenCode
    cmp #$20
    bcc RV              ; branch is A < 32 (reverse character)

    cmp #$60
    bcc B1              ; branch if A < 96 (clear bits 6 and 7)

    cmp #$80
    bcc B2              ; branch if A < 128

    cmp #$a0
    bcc B3              ; branch if A < 160

    cmp #$c0
    bcc B4              ; branch if A < 192

    cmp #$ff
    bcc RV              ; branch if A < 255
    
    lda #$7e            ; set A = 126
    bne DN

B2: and #$5f            ; clear bits 5 and 7
    bne DN

B3: ora #$40            ; if A between 128 and 159, set bit 6
    bne DN

B4: eor #$c0            ; if A between 160 and 191, flip bits 6 and 7
    bne DN

B1: and #$3f            ; clear bits 6 and 7
    bpl DN

RV: eor #$80            ; flip bit 7
DN: rts   
.endproc

; This routine renders the cursor at the current position
; Carry is set if the cursor is to be drawn, cleared otherwise
;
; The cursor is a reversed character in the cursor color, on the build's
; highlighted line too. There, erasing it leaves the character reversed in
; hlColor.
.proc renderCursor
    lda #0
    bcc :+
    lda #1
:   sta tmp1
    jsr isCursorOnHL
    ; Calculate the screen row
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    ldz #EDITFILE::rowOff
    nop
    lda (currentFile),z
    sta intOp2
    inz
    nop
    lda (currentFile),z
    sta intOp2+1
    jsr subInt16
    ldy intOp1
    phy                 ; Push row number onto CPU stack
    jsr calcScreenPtr
    ; The screen column is cx - colOff. Off the screen, which happens only
    ; between a move and the next editorScroll, there is nothing to draw or
    ; erase: editorScroll draws the screen again and then the cursor.
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    ldz #EDITFILE::colOff
    sec
    nop
    sbc (currentFile),z
    bcc OF                  ; Branch if cx < colOff
    cmp screencols
    bcc :+                  ; Branch if on the screen
OF: ply
    rts
:   taz
    nop
    lda (ptr4),z
    ldx tmp1
    bne DR              ; draw the cursor
    ldx cursorHL
    beq :+
    ora #$80            ; Erase on the highlighted line
    ldx hlColor
    bra ST
:   and #$7f
    pha
    phz                 ; getColorAtPos clobbers Z (the screen column)
    jsr getColorAtPos
    plz
    tax
    pla
    bra ST
DR: ora #$80
    pha
    ldx #SYNTAXHL_CURSOR
    lda themeColors,x
    tax
    pla
ST: nop
    sta (ptr4),z
    phx                 ; Store color on the CPU stack
    tza
    tax                 ; Transfer column to X
    pla                 ; Pop color off CPU stack
    ply                 ; Pop row number off CPU stack
    ; Fall through to setCharColor
.endproc

; This routine sets the color of a character on the screen
;    A contains color code
;    X contains zero-based column
;    Y contains zero-based row
.proc setCharColor
    sta tmp1
    stx tmp2

    jsr calcColorPtr

    ldz tmp2        ; Column number
    lda tmp1        ; Color
    nop
    sta (ptr1),z
    rts
.endproc

; This routine looks up the color of the character at the current position.
.proc getColorAtPos
    ldq currentFile
    bne L1
    ldx #SYNTAXHL_FOREGROUND
    lda themeColors,x
    rts
L1: ; If an edit buffer is currently active, the color needs to come from
    ; there instead of the line.
    jsr isEditBufActive
    bne L2
    jsr getEditBufSyntaxColor
    bra L4
L2: ldz #EDITFILE::cy+1
    nop
    lda (currentFile),z
    tax
    dez
    nop
    lda (currentFile),z
    jsr editorRowAt
    ldq ptr2
    jsr isQZero
    beq FG                  ; No line
    ; After the line's last character, the UI color
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    ldz #EDITLINE::length
    nop
    cmp (ptr2),z
    bcs FG                  ; Branch if cx >= length
    ldz #EDITLINE::syntaxHL
    neg
    neg
    nop
    lda (ptr2),z
    jsr isQZero
    bne L3
FG: ldx #SYNTAXHL_FOREGROUND
    lda themeColors,x
    rts
L3: stq ptr2
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    taz
    nop
    lda (ptr2),z
L4: tax
    lda themeColors,x
    rts
.endproc

; This routine calculates the pointer to color RAM for the given row, passed in Y.
; The row pointer is placed in ptr1.
.proc calcColorPtr
    tya             ; Copy row to A
    asl a           ; Multiply by 4
    rol a
    tax
    lda colorPtrs,x
    sta ptr1
    inx
    lda colorPtrs,x
    sta ptr1+1
    inx
    lda colorPtrs,x
    sta ptr1+2
    inx
    lda colorPtrs,x
    sta ptr1+3
    rts
.endproc

.proc resetScreenSettings
    jsr calcRowPtrs
    rts
.endproc

; Columns in X, rows in Y. Sends the KERNAL editor the Esc command for the
; mode: Esc 4 for 40 by 25, Esc 8 for 80 by 25 and Esc 5 for 80 by 50.
.proc setupScreenCols
    cpx #40
    bne :+
    ldx #'4'            ; 40 columns
    bra L2
:   cpy #25
    beq L1
    ldx #'5'            ; 50 rows
    bra L2
L1: ldx #'8'            ; 25 rows
L2: lda #CH_ESC
    jsr CHROUT
    txa
    jsr CHROUT
    rts
.endproc
