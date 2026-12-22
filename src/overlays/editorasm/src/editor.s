;
; editor.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Main editor functionality

.include "zeropage.inc"
.include "editor.inc"
.include "cbm_kernal.inc"
.include "4510macros.inc"
.include "asmlib.inc"

.export initEditor, titleScreen, screencols, screenrows, pagerows, clipboard
.export statusmsg, statusmsg_dirty, anyDirtyRows, rowPtrs, editorRun, statusbar
.export editorSetDefaultStatusMessage, updateStatusBarFilename
.export editorSetAllRowsDirty, incCurX, decCurX, initFile
.export colorPtrs, editorAllocLine, editorFreeLine, editorSetStatusMsg
.export editorNewFile, firstFile, addCurrentFile, editorHandleFileSave
.export editorHandleFileSaveAs, themeColors, checkCursorEOL, buildResultPtr
.export editorHandleWorkDisk, screenMode, ctxPtr

.import readTitleFile, editorRefreshScreen, openHelpFile, clearKeyBuf
.import renderCursor, currentEditorRow, editBufKey, initEditBuf, closeEditBuf
.import editorEnterKey, editorReadKey, editorWaitKey, clearScreen
.import showDirScreenStub, showFileScreenStub, initScreensWindow
.import saveToExisting, fileSaveAs, editorDrawMessageBar, editorCloseAllFiles
.import startTextSelection, editorCalcSelection, editorClearSelection, editorCopySelection
.import editorDeleteSelection, editorPasteClipboard, initScreen, setScreenMode
.import statusCols, buildDirty
.import editorSaveState, editorRestoreState, editorHasState, fnBuf
.import editorBuildNext, editorBuildPrev, hlLine, isHelpBuffer

.ifdef __DEBUG__
.import editorCloseAllFiles
.endif

.ifdef __EDITORTEST__
.import editorTestSP, editorTestPascal
.endif

.data

defaultStatusMsg: .byte "F1:open F3:save F5:run F7:compile F8:rebuild ", $5f, ":files "
    .byte "F9/11:errors Ctrl-X:quit", $0
.assert * - defaultStatusMsg <= DEFAULT_COLS, error, "statusmsg holds 79"
; At 40 columns. The rest of the keys are in the help file.
defaultStatusMsg40: .byte "F1:open F3:save F5:run F7:build ", $5f, ":files", $0
.assert * - defaultStatusMsg40 <= 41, error, "the message bar is 40 wide"
; A prompt is at most 40 long, so it fits at 40 columns
promptUnsavedFiles: .asciiz "Unsaved files. Exit anyway? Y/N"
promptUnsavedSwitch: .asciiz "Unsaved files. Change disk anyway? Y/N"
welcomeMsg: .asciiz "Welcome"
nofilename: .asciiz "[No Name]"
readonlymsg: .asciiz "R/O"
; The disk a file is from (updateStatusBarFilename): nothing in
; single-disk mode, then the work disk and the system disk. The 80-column
; labels, then the 40-column ones (statusColSets in screen.s).
diskLabels: .byte "      ", "Work  ", "System"
    .byte "   ", "Wrk", "Sys"
colLabel: .asciiz "C:"
rowLabel: .asciiz "R:"
fivediceFilename: .asciiz "fivedice.pas"

.bss

firstFile: .res 4           ; Pointer to first file open in the editor
titleScreen: .res 4         ; Pointer to title screen contents
clipboard: .res 4           ; Pointer to clipboard contents (linked list of CLIPLINE)
screenrows: .res 1          ; # of text rows (see setupScreen)
pagerows: .res 1            ; # of rows on display less two
screencols: .res 1          ; # of columns
statusmsg: .res DEFAULT_COLS
statusbar: .res DEFAULT_COLS
statusmsg_dirty: .res 1
anyDirtyRows: .res 1
loopCode: .res 1
compileFn: .res 17
themeColors: .res THEME_BUFSIZE
buildResultPtr: .res 2      ; The app's BUILDRESULT (see EDITORCTX)
ctxPtr: .res 2              ; The EDITORCTX editorRun was given
screenMode: .res 1          ; SCREENMODE_* (see setScreenMode)

rowPtrs: .res 200           ; 50 rows * 4 bytes -- pointers to screen memory for each row
colorPtrs: .res 200         ; 50 rows * 4 bytes -- pointers to color RAM

prevRow: .res 4
freeLinePtr: .res 4         ; The line editorFreeLine is freeing

.code

.proc initEditor
    lda #0
    sta statusmsg
    sta statusmsg_dirty
    lda #1
    sta anyDirtyRows

    jsr clearKeyBuf

    jsr initScreen          ; Blanks the status bar too

    jsr editorSetDefaultStatusMessage

    jsr clearScreen

    ; Read the title file
    jsr initTitleFile
    lda #1
    sta anyDirtyRows

    lda #0
    tax
    tay
    taz
    stq currentFile
    stq firstFile
    stq clipboard

    ; Check if a state file exists
    jsr editorHasState
    beq :+
    jsr editorRestoreState

:   lda #EDITOR_LOOP_CONTINUE
    sta loopCode

    jsr initEditBuf
    
    rts
.endproc

; A/X: the EDITORCTX editorRun was given. Copies its theme colors (see
; loadDefaultTheme) and its screen mode, which initScreen sets up, and keeps
; its build result pointer and its own address, so setScreenMode can write
; the mode back.
.proc copyThemeColors
    sta ptr1
    stx ptr1+1
    sta ctxPtr
    stx ctxPtr+1

    ldy #EDITORCTX::screenMode
    lda (ptr1),y
    sta screenMode

    ldy #EDITORCTX::themeColors+1
L1: lda (ptr1),y
    sta themeColors-EDITORCTX::themeColors,y
    iny
    cpy #EDITORCTX::themeColors+THEME_BUFSIZE
    bne L1

    ldy #EDITORCTX::buildResult
    lda (ptr1),y
    sta buildResultPtr
    iny
    lda (ptr1),y
    sta buildResultPtr+1

    ; No line is highlighted until editorRefreshScreen finds one
    lda #$ff
    sta hlLine
    sta hlLine+1

    rts
.endproc

.proc initTitleFile
    ; Allocate memory
    lda #.sizeof(EDITFILE)
    ldx #0
    jsr heapAlloc
    stq titleScreen
    stq currentFile
    ; Clear the EDITFILE struct
    ldz #.sizeof(EDITFILE)-1
    lda #0
:   nop
    sta (currentFile),z
    dez
    bpl :-
    jmp readTitleFile
.endproc

.proc decCurX
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    sec
    sbc #1
    nop
    sta (currentFile),z
    rts
.endproc

.proc incCurX
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    clc
    adc #1
    nop
    sta (currentFile),z
    rts
.endproc

; This routine allocates a new EDITLINE structure and leaves the
; address in ptr1.
.proc editorAllocLine
    lda #.sizeof(EDITLINE)
    ldx #0
    jsr heapAlloc
    neg
    neg
    sta ptr1
    ldz #.sizeof(EDITLINE)-1
    lda #0
:   nop
    sta (ptr1),z
    dez
    bpl :-
    ; Mark the line as dirty
    ldz #EDITLINE::dirty
    lda #1
    nop
    sta (ptr1),z
    rts
.endproc

; This routine looks at the open files. If any are unsaved it sets the Z flag.
; Otherwise, the Z flag is cleared.
.proc editorAnyUnsavedFiles
    ldq firstFile
    stq ptr1
L1: jsr isQZero
    beq DN
    ldz #EDITFILE::dirty
    nop
    lda (ptr1),z
    beq L2
DN: rts
L2: ldz #EDITFILE::nextFile
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    bra L1
.endproc

.proc editorProcessKeypress
    lda #EDITOR_LOOP_CONTINUE
    sta loopCode

    jsr editorWaitKey

    cmp #CH_25_ROWS
    bne :+
    jmp editorHandle25Rows
:   cmp #CH_50_ROWS
    bne :+
    jmp editorHandle50Rows
:   cmp #CH_40_COLS
    bne :+
    jmp editorHandle40Cols
    ; Stepping through the build's errors works with no file open too
:   cmp #CH_F11
    bne :+
    jmp editorBuildNext
:   cmp #CH_F9
    bne :+
    jmp editorBuildPrev
    ; The rest of the keys work on the current file, except a few. With no
    ; file open (all of them closed) only those few do anything.
:   jsr isFileOpen
    bcs :+
    jmp editorNoFileKey
:   cmp #CH_CURS_DOWN
    bne :+
    jmp editorCursorDown
:   cmp #CH_CURS_UP
    bne :+
    jmp editorCursorUp
:   cmp #CH_CURS_LEFT
    bne :+
    jmp editorCursorLeft
:   cmp #CH_CURS_RIGHT
    bne :+
    jmp editorCursorRight
:   jsr editorHandleSelectionKeys
    bcc :+
    rts
:   cmp #CTRL_X
    bne :+
    jmp editorHandleCtrlX
:   cmp #CH_HOME
    bne :+
    jmp editorHome
:   cmp #CH_BACKARROW
    bne :+
    jmp showFileScreenStub
:   cmp #CH_F1
    bne :+
    jmp showDirScreenStub
:   cmp #CH_F3
    bne :+
    jmp editorHandleFileSave
:   cmp #CH_F5
    bne :+
    jmp editorHandleRunAndCompile
:   cmp #CH_F7
    bne :+
    jmp editorHandleRunAndCompile
:   cmp #CH_F8
    bne :+
    jmp editorHandleRunAndCompile
:   cmp #CH_F4
    bne :+
    jmp editorHandleTheme
.ifdef __DEBUG__
:   cmp #CH_F10
    bne :+
    jmp editorHandleDebugKey
.endif
:   cmp #CH_HELP
    bne :+
    jmp editorHandleHelp
:   cmp #CTRL_B
    bne :+
    jmp editorHandleCtrlB
:   cmp #CTRL_E
    bne :+
    jmp editorHandleCtrlE
:   cmp #CTRL_J
    bne :+
    jmp editorHandleCtrlJ
:   cmp #CTRL_K
    bne :+
    jmp editorHandleCtrlK
:   cmp #CTRL_P
    bne :+
    jmp editorHandleCtrlP
:   cmp #CTRL_N
    bne :+
    jmp editorHandleCtrlN
:   cmp #CTRL_U
    bne :+
    jmp editorHandleCtrlU
:   cmp #CTRL_V
    bne :+
    jmp editorHandleCtrlV
:   cmp #CTRL_W
    bne :+
    jmp editorHandleCtrlW
:   cmp #CTRL_Y
    bne :+
    jmp editorHandleCtrlY
    ; The rest of the keys are file-modifying.
    ; Check if a file is currently open
:   jsr isFileOpen
    bcc DN
    ; Check if the file is read-only and ignore the keystroke if so.
    jsr isReadOnly
    bcs DN                  ; Branch if file is read-only
    jsr isEditKey
    bcc DN                  ; Branch if the key does nothing to the text
    jsr isDirty
    bcs :+
    pha                     ; Save the keystroke on the stack
    lda #1
    ldz #EDITFILE::dirty
    nop
    sta (currentFile),z
    jsr updateStatusBarFilename
    pla                     ; Pop the keystroke back off the stack
:   cmp #CH_ENTER
    bne :+
    jsr editBufKey
    jmp editorEnterKey
:   cmp #CH_TAB
    bne :+
:   ; Any other keystroke handled by editGapBuf
    jmp editBufKey
DN: rts
.endproc

.ifdef __DEBUG__
.proc editorHandleDebugKey
    jsr editorCloseAllFiles
    lda #EDITOR_LOOP_DEBUG
    sta loopCode
    rts
.endproc
.endif

.proc editorCursorUp
    ; First, make sure the cursor position > 0
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    inz
    nop
    ora (currentFile),z
    beq DN                  ; Branch if row is already 0
    jsr closeEditBuf
    clc
    jsr renderCursor
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    sec
    sbc #1
    nop
    sta (currentFile),z
    inz
    nop
    lda (currentFile),z
    sbc #0
    nop
    sta (currentFile),z
    jsr checkCursorEOL
    jsr editorCalcSelection
DN: rts
.endproc

.proc editorCursorDown
    ; First, make sure the cursor isn't moving past the last line of the file
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    ldz #EDITFILE::numLines
    nop
    lda (currentFile),z
    sta intOp2
    inz
    nop
    lda (currentFile),z
    sta intOp2+1
    jsr geInt16
    bne DN

    jsr closeEditBuf

    clc
    jsr renderCursor
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    clc
    adc #1
    nop
    sta (currentFile),z
    inz
    nop
    lda (currentFile),z
    adc #0
    nop
    sta (currentFile),z
    jsr checkCursorEOL
    jsr editorCalcSelection
DN: rts
.endproc

.proc editorCursorLeft
    jsr editBufKey
    bcs DN                  ; Branch if editGapBuf handled the key
    ; First, make sure the cursor position > 0
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    beq UP                  ; Branch if column is already 0
    clc
    jsr renderCursor
    jsr decCurX
    jmp DN
UP: ; Cursor is in first column. Is it also in the first row?
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    inz
    nop
    ora (currentFile),z
    beq DN                  ; Branch if also in first row
    ; Move up one row and put the cursor at the end of the row
    jsr editorCursorUp
    jsr currentEditorRow
    ldz #EDITLINE::length
    nop
    lda (ptr2),z
    ldz #EDITFILE::cx
    nop
    sta (currentFile),z
DN: jsr editorCalcSelection
    rts
.endproc

.proc editorCursorRight
    jsr editBufKey
    bcs DN                  ; Branch if editGapBuf handled the key
    ; First, check if the cursor is at the end of the line
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    sta tmp1
    jsr currentRowLength
    cmp tmp1
    beq DW
    clc
    jsr renderCursor
    jsr incCurX
    jmp DN
DW: ; Make sure we're not already on the last row
    ldz #EDITFILE::numLines
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    sta intOp2
    inz
    nop
    lda (currentFile),z
    sta intOp2+1
    jsr eqInt16
    bne DN
    clc
    jsr renderCursor
    ; Move to the next line
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    clc
    adc #1
    nop
    sta (currentFile),z
    inz
    nop
    lda (currentFile),z
    adc #0
    nop
    sta (currentFile),z
    ; Put the cursor in the first column
    ldz #EDITFILE::cx
    lda #0
    nop
    sta (currentFile),z
    sec
    jsr renderCursor
DN: jsr editorCalcSelection
    rts
.endproc

.proc editorHome
    jsr editBufKey
    bcs DN                  ; Branch if editGapBuf handled the key
    clc
    jsr renderCursor
    ldz #EDITFILE::cx
    lda #0
    nop
    sta (currentFile),z
    sec
    jsr renderCursor
DN: rts
.endproc

; This routine frees memory for the line in Q: its text, its syntax
; highlighting and the line. heapFree ignores a null pointer and changes
; ptr1, so the line is kept in freeLinePtr.
.proc editorFreeLine
    jsr isQZero
    bne :+
    rts
:   stq freeLinePtr
    stq ptr1
    ldz #EDITLINE::buffer
    neg
    neg
    nop
    lda (ptr1),z
    jsr heapFree
    ldq freeLinePtr
    stq ptr1
    ldz #EDITLINE::syntaxHL
    neg
    neg
    nop
    lda (ptr1),z
    jsr heapFree
    ldq freeLinePtr
    jmp heapFree
.endproc

; This routine checks if the cursor position is past the end of the line.
; This called by editorCursorUp and editorCursorDown. If the cursor is
; past the EOL, it places the cursor at the last character on the line.
.proc checkCursorEOL
    ; Look up the cursor position
    ldz #EDITFILE::cx
    nop
    lda (currentFile),z
    sta tmp1
    ; Look up the length of the new line
    jsr currentRowLength
    cmp tmp1
    bcs DN
    ; Move to the cursor to the end of the new line
    ldz #EDITFILE::cx
    nop
    sta (currentFile),z
DN: rts
.endproc

; Returns the length of the current line in A. The cursor can be on the
; line after a file's last line (see readFile), which doesn't exist yet. Its
; length is 0.
.proc currentRowLength
    jsr currentEditorRow
    ldq ptr2
    jsr isQZero
    bne :+
    lda #0
    rts
:   ldz #EDITLINE::length
    nop
    lda (ptr2),z
    rts
.endproc

.proc editorNewFile
    jsr initFile
.ifdef __EDITORTEST__
    lda editorTestPascal    ; A test can make new files Pascal files
    ldz #EDITFILE::isPascal
    nop
    sta (currentFile),z
.endif
    jsr addCurrentFile
    jsr updateStatusBarFilename
    jsr editorSetDefaultStatusMessage
    jsr clearScreen
    jsr editorSetAllRowsDirty
    rts
.endproc

; This routine is the main loop of the editor. It runs until
; the user exits, or wants to run or compile code. The
; EDITOR_LOOP value is returned in A.
; A/X contains pointer to the theme colors block to copy from
.proc editorRun
.ifdef __EDITORTEST__
    phx                     ; X is the high byte of the EDITORCTX
    tsx                     ; editorTestNextKey returns from here
    inx                     ; The stack pointer before the PHX
    stx editorTestSP
    plx
.endif
    ; A/X is the EDITORCTX: the theme colors and the build result
    jsr copyThemeColors
    jsr initScreensWindow   ; The window must be loaded again
    jsr initEditor
L1: lda loopCode
    cmp #EDITOR_LOOP_CONTINUE
    bne L2
    jsr editorRefreshScreen
    jsr editorProcessKeypress
    bra L1
L2: lda loopCode
    ldx #<compileFn
    ldy #>compileFn
    rts
.endproc

.proc editorHandle25Rows
    lda #SCREENMODE_80X25
    bra editorChangeScreenSize
.endproc

; The KERNAL has no 40 by 50 mode, so 40 columns is always 25 rows
.proc editorHandle40Cols
    lda #SCREENMODE_40X25
    bra editorChangeScreenSize
.endproc

.proc editorHandle50Rows
    lda #SCREENMODE_80X50
    ; Fall through to editorChangeScreenSize
.endproc

; The mode (SCREENMODE_*) in A. The edit buffer is closed, so every row is
; drawn from the file. A colOff past the new width's limit is brought back
; by the next editorScroll (editorHScroll). setupScreen blanks the status
; bar, which is filled again in the new width's layout, and the message bar
; gets the default message for the width.
.proc editorChangeScreenSize
    pha
    jsr closeEditBuf        ; Does nothing if no buffer is open
    pla
    jsr setScreenMode
    jsr updateStatusBarFilename
    jsr editorSetDefaultStatusMessage
    jsr clearScreen
    jsr editorSetAllRowsDirty
    lda #1
    sta anyDirtyRows
    sta statusmsg_dirty
    rts
.endproc

; This routine handles the user pressing Ctrl+B or Esc+B
; which moves the cursor to the top of the file
.proc editorHandleCtrlB
    clc
    jsr renderCursor
    jsr closeEditBuf
    lda #0
    ldz #EDITFILE::rowOff
    nop
    sta (currentFile),z
    inz
    nop
    sta (currentFile),z
    ldz #EDITFILE::cy
    nop
    sta (currentFile),z
    inz
    nop
    sta (currentFile),z
    ldz #EDITFILE::cx
    nop
    sta (currentFile),z
    jsr editorSetAllRowsDirty
    rts
.endproc

; This routine handles the user pressing Ctrl+E or Esc+E
; which moves the cursor to the bottom of the file
.proc editorHandleCtrlE
    clc
    jsr renderCursor
    jsr closeEditBuf
    ; Calculate numLines-screenrows
    ldz #EDITFILE::numLines
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    lda screenrows
    sta intOp2
    lda #0
    sta intOp2+1
    jsr subInt16
    ; Stop numLines-screenrows in rowOff
    ldz #EDITFILE::rowOff
    lda intOp1
    bpl :+
    lda #0
    sta intOp1
    sta intOp1+1
:   nop
    sta (currentFile),z
    inz
    lda intOp1+1
    nop
    sta (currentFile),z
    ldz #EDITFILE::cx
    lda #0
    nop
    sta (currentFile),z
    ldz #EDITFILE::numLines
    nop
    lda (currentFile),z
    pha
    inz
    nop
    lda (currentFile),z
    ldz #EDITFILE::cy+1
    nop
    sta (currentFile),z
    dez
    pla
    nop
    sta (currentFile),z
    jsr editorSetAllRowsDirty
    rts
.endproc

; This routine handles the user pressing Ctrl+J or Esc+J
; which moves the cursor to the first column
.proc editorHandleCtrlJ
    clc
    jsr renderCursor
    ldz #EDITFILE::cx
    lda #0
    nop
    sta (currentFile),z
    jmp renderCursor
.endproc

; This routine handles the user pressing Ctrl+K or Esc+K
; which moves the cursor to the last character on the line
.proc editorHandleCtrlK
    jsr closeEditBuf
    clc
    jsr renderCursor
    jsr currentRowLength
    ldz #EDITFILE::cx
    nop
    sta (currentFile),z
    sec
    jmp renderCursor
.endproc

; This routine handles the user pressing CTRL+N or Esc+Dn
; which does a page-down.
.proc editorHandleCtrlN
    clc
    jsr renderCursor
    jsr closeEditBuf
    ; Add screenrows to rowOff (top row on screen)
    ldz #EDITFILE::rowOff
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    lda screenrows
    sta intOp2
    lda #0
    sta intOp2+1
    jsr addInt16
    ; Is rowOff > numLines-screenrows?
    lda intOp1
    pha
    lda intOp1+1
    pha
    ldz #EDITFILE::numLines
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    lda screenrows
    sta intOp2
    lda #0
    sta intOp2+1
    jsr subInt16
    lda intOp1              ; numLines-screenrows in intOp2
    sta intOp2
    lda intOp1+1
    sta intOp2+1
    pla                     ; The new rowOff back in intOp1
    sta intOp1+1
    pla
    sta intOp1
    jsr geInt16
    beq :+
    lda intOp2
    sta intOp1
    lda intOp2+1
    sta intOp1+1
    bpl :+                  ; A file shorter than the screen: row 0
    lda #0
    sta intOp1
    sta intOp1+1
:   ldz #EDITFILE::rowOff   ; Store difference back in rowOff
    lda intOp1
    nop
    sta (currentFile),z
    inz
    lda intOp1+1
    nop
    sta (currentFile),z
    ; Add screenrows to cy
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    lda screenrows
    sta intOp2
    lda #0
    sta intOp2+1
    jsr addInt16
    ; Is cy > numLines?
    ldz #EDITFILE::numLines
    nop
    lda (currentFile),z
    sta intOp2
    inz
    nop
    lda (currentFile),z
    sta intOp2+1
    jsr geInt16
    beq :+
    lda intOp2
    sta intOp1
    lda intOp2+1
    sta intOp1+1
:   ldz #EDITFILE::cy
    lda intOp1
    nop
    sta (currentFile),z
    inz
    lda intOp1+1
    nop
    sta (currentFile),z
    jsr checkCursorEOL
    jmp editorSetAllRowsDirty
.endproc

; This routine handles the user pressing CTRL+P or Esc+Up
; which does a page-up.
.proc editorHandleCtrlP
    clc
    jsr renderCursor
    jsr closeEditBuf
    ; Subtract screenrows from rowOff (top row on screen)
    ldz #EDITFILE::rowOff
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    lda screenrows
    sta intOp2
    lda #0
    sta intOp2+1
    jsr subInt16
    lda intOp1+1
    bpl :+                  ; branch if rowOffset >= 0
    lda #0                  ; make it zero
    sta intOp1
    sta intOp1+1
:   ldz #EDITFILE::rowOff   ; Store difference back in rowOff
    lda intOp1
    nop
    sta (currentFile),z
    inz
    lda intOp1+1
    nop
    sta (currentFile),z
    ; Subtract screenrows from cy
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    lda screenrows
    sta intOp2
    lda #0
    sta intOp2+1
    jsr subInt16
    lda intOp1+1
    bpl :+
    lda #0
    sta intOp1
    sta intOp1+1
:   ldz #EDITFILE::cy
    lda intOp1
    nop
    sta (currentFile),z
    inz
    lda intOp1+1
    nop
    sta (currentFile),z
    jsr checkCursorEOL
    jmp editorSetAllRowsDirty
.endproc

; This routine sets the carry if the key in A changes the text: a character
; to insert, or one of the keys editBufKey and editorEnterKey handle. Other
; keys, such as control codes and the function keys the editor doesn't use
; ($f1 to $fe), are ignored. A is kept.
.proc isEditKey
    cmp #CH_ENTER
    beq YS
    cmp #CH_BACKSPACE
    beq YS
    cmp #CH_TAB
    beq YS
    cmp #CH_INS
    beq YS
    cmp #CH_DELETE_SOL
    beq YS
    cmp #CH_DELETE_EOL
    beq YS
    cmp #$20
    bcc NO                  ; A control code
    cmp #$80
    bcc YS
    cmp #$a0
    bcc NO                  ; A control code
    cmp #CH_F1
    bcc YS
    cmp #$ff
    beq YS
NO: clc
    rts
YS: sec
    rts
.endproc

; This routine handles a key when no file is open (see
; editorProcessKeypress). The key is in A.
.proc editorNoFileKey
    cmp #CTRL_X
    bne :+
    jmp editorHandleCtrlX
:   cmp #CH_BACKARROW
    bne :+
    jmp showFileScreenStub
:   cmp #CH_F1
    bne :+
    jmp showDirScreenStub
:   cmp #CH_F4
    bne :+
    jmp editorHandleTheme
:   cmp #CH_HELP
    bne :+
    jmp editorHandleHelp
:   rts
.endproc

; This routine handles the user pressing Help, which opens the help file
.proc editorHandleHelp
    jsr closeEditBuf        ; The help file becomes the current file
    jmp openHelpFile
.endproc

; This routine handles the user pressing CTRL+U
; which pastes from the clipboard.
.proc editorHandleCtrlU
    ; First, we want to close out any open gap buffer
    jsr closeEditBuf
    jsr editorPasteClipboard
    rts
.endproc

; This handles the user pressing CTRL+V or Esc+V
; which scrolls the display up one line.
.proc editorHandleCtrlV
    ; First see if the row offset is already zero
    ldz #EDITFILE::rowOff
    nop
    lda (currentFile),z
    bne :+
    inz
    nop
    lda (currentFile),z
    bne :+
    rts
:   clc
    jsr renderCursor
    jsr closeEditBuf
    ldz #EDITFILE::rowOff
    nop
    lda (currentFile),z
    sec
    sbc #1
    nop
    sta (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sbc #0
    nop
    sta (currentFile),z
    sta intOp1+1
    ; If cy > rowOff+screenrows then set cy = rowOff+screenrows
    lda screenrows
    sta intOp2
    lda #0
    sta intOp2+1
    jsr addInt16
    lda intOp1
    sta intOp2
    lda intOp1+1
    sta intOp2+1
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    jsr geInt16
    beq :+
    dew intOp2
    ldz #EDITFILE::cy
    lda intOp2
    nop
    sta (currentFile),z
    inz
    lda intOp2+1
    nop
    sta (currentFile),z
:   jsr editorSetAllRowsDirty
    rts
.endproc

; This handles the user pressing CTRL+W or Esc+W
; which scrolls the display down one line.
.proc editorHandleCtrlW
    ; Don't scroll past the end of the file
    ldz #EDITFILE::rowOff
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    ldz #EDITFILE::numLines
    nop
    lda (currentFile),z
    sta intOp2
    inz
    nop
    lda (currentFile),z
    sta intOp2+1
    jsr geInt16
    beq :+
    rts
:   clc
    jsr renderCursor
    jsr closeEditBuf
    ldz #EDITFILE::rowOff
    nop
    lda (currentFile),z
    clc
    adc #1
    nop
    sta (currentFile),z
    sta intOp2
    inz
    nop
    lda (currentFile),z
    adc #0
    nop
    sta (currentFile),z
    sta intOp2+1
    ldz #EDITFILE::cy
    nop
    lda (currentFile),z
    sta intOp1
    inz
    nop
    lda (currentFile),z
    sta intOp1+1
    jsr ltInt16
    beq :+
    lda intOp2+1
    nop
    sta (currentFile),z
    dez
    lda intOp2
    nop
    sta (currentFile),z
:   jsr editorSetAllRowsDirty
    rts
.endproc

; This routine handles the user pressing CTRL+X
; which exits the editor. It checks for any unsaved files
; and prompts the user if they want to exit anyway.
.proc editorHandleCtrlX
    jsr editorAnyUnsavedFiles
    beq :+
    jsr editorPromptUnsavedFiles
    beq :+
    rts
:   lda #EDITOR_LOOP_QUIT
    sta loopCode
    rts
.endproc

; This routine handles the user pressing CTRL+Y
; which begins a text selection.
.proc editorHandleCtrlY
    ; First, we want to close out any open gap buffer
    jsr closeEditBuf
    jsr startTextSelection
    jsr editorCalcSelection
    rts
.endproc

; This routine handles the user saving the file.
; It saves to an existing file if the filename is set.
; If not, it prompts for the filename.
; If the user elects not to provide a filename, the carry flag
; is cleared on exit. In all other cases, the carry flag is set.
.proc editorHandleFileSave
    ldq currentFile
    jsr isQZero
    beq DN
    ldz #EDITFILE::dirty
    nop
    lda (currentFile),z
    beq DN
    jsr closeEditBuf
    ; See if a filename has been set
    ldz #EDITFILE::filename
    nop
    lda (currentFile),z
    beq editorHandleFileSaveAs
    jsr saveToExisting
    ldz #EDITFILE::dirty
    lda #0
    nop
    sta (currentFile),z
    jsr updateStatusBarFilename
    jsr editorSetDefaultStatusMessage
DN: sec
    rts
.endproc

; This routine is handles save-as.
; On return, the carry flag is set if the file
; was saved. It is cleared if the user did not
; enter a valid filename.
.proc editorHandleFileSaveAs
    ldq currentFile
    jsr isQZero
    beq DN
    jsr closeEditBuf
    jsr fileSaveAs
    sta tmp1
    bcs :+
    rts
    ; Copy the filename
:   ldx #0
    ldz #EDITFILE::filename
:   lda fnBuf,x
    nop
    sta (currentFile),z
    inz
    inx
    cpx tmp1
    bne :-
    lda #0
    nop
    sta (currentFile),z
    ldz #EDITFILE::dirty
    lda #0
    nop
    sta (currentFile),z
    ; The file is now the one on the work disk, even if it was read-only
    jsr makeWorkFile
    jsr updateStatusBarFilename
    jsr editorSetDefaultStatusMessage
DN: sec
    rts
.endproc

; Makes the current file the work disk's and writable
.proc makeWorkFile
    lda #0
    ldz #EDITFILE::readOnly
    nop
    sta (currentFile),z
    lda workDevice
    ldz #EDITFILE::device
    nop
    sta (currentFile),z
    rts
.endproc

; Writes the current file, read-only from the system disk, to the work
; disk under its own name, over any file of that name there. It is then
; the work disk's file and writable.
.proc copyToWorkDisk
    jsr makeWorkFile
    jsr saveToExisting
    jmp updateStatusBarFilename
.endproc

.proc editorHandleRunAndCompile
    pha             ; Save the keystroke

    ; See if a file is currently open
    ldq currentFile
    jsr isQZero
    bne L1
    pla
    rts

L1: ; See if the file is read-only. The help file isn't built. A file
    ; from the system disk is copied to the work disk and built there.
    ldz #EDITFILE::readOnly
    nop
    lda (currentFile),z
    beq L2
    jsr isHelpBuffer
    bne :+
    pla
    rts
:   jsr copyToWorkDisk

L2: jsr closeEditBuf
    jsr editorSaveAllFiles
    jsr editorAnyUnsavedFiles
    beq L3
    pla
    rts

L3: pla
    ldx #EDITOR_LOOP_RUN
    cmp #CH_F5
    beq L5
    ldx #EDITOR_LOOP_REBUILD
    cmp #CH_F8
    beq L5
    ldx #EDITOR_LOOP_COMPILE
L5: stx loopCode
    jsr copyCompileFn
    jsr editorSaveState
    jsr editorCloseAllFiles
    rts
.endproc

; This routine copies the filename of the currently-open file to compileFn.
.proc copyCompileFn
    ldz #EDITFILE::filename
    ldx #0
:   nop
    lda (currentFile),z
    beq :+
    sta compileFn,x
    inx
    inz
    bne :-
:   sta compileFn,x
    rts
.endproc

; W in the file screen: the work disk dialog, to change the work disk.
; The open files are the old disk's, so they are closed, not kept in the
; state: the files with names are saved, and changes to the rest are
; dropped if the user says so.
.proc editorHandleWorkDisk
    jsr editorSaveAllFiles
    jsr editorAnyUnsavedFiles
    beq L1                  ; Every file is saved
    lda #<promptUnsavedSwitch
    ldx #>promptUnsavedSwitch
    jsr editorPromptUnsavedMsg
    beq :+
    rts
    ; Drop the changes, so closing the files doesn't ask about them
:   ldq firstFile
L2: stq ptr1
    jsr isQZero
    beq L1
    lda #0
    ldz #EDITFILE::dirty
    nop
    sta (ptr1),z
    ldz #EDITFILE::nextFile
    neg
    neg
    nop
    lda (ptr1),z
    bra L2
L1: jsr editorCloseAllFiles
    lda #EDITOR_LOOP_WORKDISK
    sta loopCode
    rts
.endproc

.proc editorHandleTheme
    jsr editorSaveState
    jsr editorCloseAllFiles
    lda #EDITOR_LOOP_THEME
    sta loopCode
    rts
.endproc

; This routine is called to handle keystrokes that are special
; while a text selection is active. If the key was handled,
; the carry flag is set on return. Otherwise, the carry flag is
; cleared and the keystroke is handled normally.
.proc editorHandleSelectionKeys
    sta tmp1            ; Save the keystroke

    ; Is a file currently open?
    ldq currentFile
    jsr isQZero
    beq NO

    ; Is a selection active?
    ldz #EDITFILE::inSelection
    nop
    lda (currentFile),z
    beq NO

    lda tmp1            ; Restore the keystroke
    cmp #CH_BACKSPACE
    bne :+
    jsr editorDeleteSelection
    bra CL

:   cmp #CH_BACKARROW
    beq CL

    ora #$80
    cmp #'C'
    bne :+
    jsr editorCopySelection
    bra CL

:   ; Is the file read only?
    ldz #EDITFILE::readOnly
    nop
    lda (currentFile),z
    bne NO

    lda tmp1
    ora #$80
    cmp #'X'
    bne :+
    jsr editorCopySelection
    jsr editorDeleteSelection

CL: jsr editorClearSelection

:   sec
    rts

NO: lda tmp1
    clc
    rts
.endproc

; This routine prompts the user with a message of unsaved files
; and asks them if want to exit anyway. If the user wants to exit
; without saving, the Z flag is set. Otherwise it is cleared.
.proc editorPromptUnsavedFiles
    lda #<promptUnsavedFiles
    ldx #>promptUnsavedFiles
    ; Fall through
.endproc

; The same, with the question in A/X
.proc editorPromptUnsavedMsg
    jsr editorSetStatusMsg
    jsr editorRefreshScreen
L1: jsr editorReadKey
    ora #$80
    cmp #'Y'
    beq YS
    cmp #'N'
    beq NO
    bra L1
NO: jsr editorSetDefaultStatusMessage
    lda #1
YS: rts
.endproc

; This routine saves all files that have filenames.
.proc editorSaveAllFiles
    ; Preserve the currentFile
    ldq currentFile
    pha
    phx
    phy
    phz
    
    ldq firstFile
    stq ptr1

L1: ldq ptr1
    jsr isQZero
    beq L3

    ldz #EDITFILE::dirty
    nop
    lda (ptr1),z
    beq L2
    ; Does the file have a filename?
    ldz #EDITFILE::filename
    nop
    lda (ptr1),z
    beq L2
    ; Save the file
    ldq ptr1
    stq currentFile
    jsr saveToExisting
    ldz #EDITFILE::dirty
    lda #0
    nop
    sta (currentFile),z
    ; Put currentFile back into ptr1
    ldq currentFile
    stq ptr1

L2: ldz #EDITFILE::nextFile
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    bra L1

L3: ; Restore currentFile
    plz
    ply
    plx
    pla
    stq currentFile
    rts
.endproc

; This routine sets the dirty flag for all lines in the current file
.proc editorSetAllRowsDirty
    ; Check if a file is currently open
    ldq currentFile
    jsr isQZero
    beq DN
    lda #1
    sta anyDirtyRows
    ldz #EDITFILE::firstLine
    neg
    neg
    nop
    lda (currentFile),z
    neg
    neg
    sta ptr1
L1: ldq ptr1
    jsr isQZero
    beq DN
    ldz #EDITLINE::dirty
    lda #1
    nop
    sta (ptr1),z
    ldz #EDITLINE::next
    neg
    neg
    nop
    lda (ptr1),z
    neg
    neg
    sta ptr1
    jmp L1
DN: rts
.endproc

.proc editorSetStatusMsg
    sta ptr1
    stx ptr1+1

    ldy #0
:   lda (ptr1),y
    sta statusmsg,y
    beq :+
    iny
    bne :-
:   lda #1
    sta statusmsg_dirty
    rts
.endproc

.proc editorSetDefaultStatusMessage
    lda #<defaultStatusMsg
    ldx #>defaultStatusMsg
    ldy screencols
    cpy #DEFAULT_COLS
    beq editorSetStatusMsg
    lda #<defaultStatusMsg40
    ldx #>defaultStatusMsg40
    bra editorSetStatusMsg
.endproc

; This routine allocates an EDITFILE structure, clears it,
; and stores the pointer in currentFile.
.proc initFile
    lda #.sizeof(EDITFILE)
    ldx #0
    jsr heapAlloc
    neg
    neg
    sta currentFile
    ; Clear the file memory
    lda #0
    ldz #.sizeof(EDITFILE)-1
:   nop
    sta (currentFile),z
    dez
    bpl :-
    ; A new file is on the work disk (openFileDev sets a read file's)
    lda workDevice
    ldz #EDITFILE::device
    nop
    sta (currentFile),z
    rts
.endproc

; This routine checks if a file is currently open
; If so, the carry flag is set.
; A is preserved
.proc isFileOpen
    pha             ; Save the accumulator
    ldq currentFile
    jsr isQZero
    beq NO
    pla
    sec
    rts
NO: pla
    clc
    rts
.endproc

; This routine checks if the current file is open read-only.
; If so, it sets the carry flag. If not, the carry flag is cleared.
; A is preserved, X and Z are destroyed.
.proc isReadOnly
    ldz #EDITFILE::readOnly
    bra checkFileFlag
.endproc

; This routine checks if the current file is dirty (modified).
; If so, it sets the carry flag. If not, the carry flag is cleared.
; A is preserved, X and Z are destroyed.
.proc isDirty
    ldz #EDITFILE::dirty
    ; Fall through to checkFileFlag
.endproc

; This routine checks a file's flag. If the flag is non-zero, the
; carry flag is set. Otherwise it is cleared.
; Z contains index of flag in EDITFILE structure.
; A is preserved, X and Z are destroyed.
.proc checkFileFlag
    tax                             ; Save the keystroke in X
    clc                             ; Assume flag is not set
    nop
    lda (currentFile),z
    beq :+                          ; Branch if not not set
    sec                             ; Set the carry flag (flag is set)
:   txa                             ; Copy the keystroke back to A
    rts
.endproc

; It is called whenever the current file changes, so it draws the build
; line again too: at 40 columns an entry leaves out the current file's name.
.proc updateStatusBarFilename
    lda #1
    sta buildDirty
    neg
    neg
    lda currentFile
    jsr isQZero
    bne L1
    ; No file currently open
    ldx #0
:   lda welcomeMsg,x    ; Copy the welcome message
    beq :+
    sta statusbar,x
    inx
    bne :-
:   lda #' '            ; Fill the rest with spaces
    sta statusbar,x
    inx
    cpx screencols
    bne :-
    rts
L1: neg
    neg
    sta ptr1            ; currentFile in ptr1
    ldz #EDITFILE::filename
    ldx #0
    nop
    lda (ptr1),z        ; load the first character
    beq L2              ; no filename
:   nop
    lda (ptr1),z
    beq L3
    sta statusbar,x
    inx
    inz
    bne :-
L2: lda nofilename,x
    beq L4
    sta statusbar,x
    inx
    bne L2
L3: ldz #EDITFILE::dirty
    nop
    lda (ptr1),z
    beq L4
    lda #'*'
    sta statusbar,x
    inx
L4: lda #' '
:   cpx #18
    beq :+
    sta statusbar,x
    inx
    bne :-
:   jsr isReadOnly
    bcs L5
    ; File is not read-only
    ldy #3
    lda #' '
    ldx statusCols+STATUSCOLS::ro
:   sta statusbar,x
    inx
    dey
    bne :-
    beq L6
L5: ; File is read-only
    ldy #0
    ldx statusCols+STATUSCOLS::ro
:   lda readonlymsg,y
    beq L6
    sta statusbar,x
    inx
    iny
    bne :-
L6: ; With a work disk, the disk the file is from: label 0, 1 or 2 in Y
    ldy #0
    lda workDevice
    cmp sysDevice
    beq L8
    iny
    ldz #EDITFILE::device
    nop
    lda (currentFile),z
    cmp workDevice
    beq L8
    iny
L8: lda statusCols+STATUSCOLS::diskOff
:   dey                     ; Its offset in diskLabels
    bmi :+
    clc
    adc statusCols+STATUSCOLS::diskLen
    bra :-
:   tay
    ldx statusCols+STATUSCOLS::disk
    ldz statusCols+STATUSCOLS::diskLen
:   lda diskLabels,y
    sta statusbar,x
    inx
    iny
    dez
    bne :-
    ldx statusCols+STATUSCOLS::xLabel
    ldy #0
:   lda colLabel,y
    beq L7
    sta statusbar,x
    inx
    iny
    bne :-
L7: ldx statusCols+STATUSCOLS::yLabel
    ldy #0
:   lda rowLabel,y
    beq :+
    sta statusbar,x
    inx
    iny
    bne :-
:   rts
.endproc

; This routine adds the file pointer in currentFile to the linked list
; of open files, stored in firstFile.
.proc addCurrentFile
    ; Check if firstFile is null
    ldq firstFile
    jsr isQZero
    bne L1              ; Branch if not null
    ; firstFile is null, so store currentFile there and exit
    ldq currentFile
    stq firstFile
    rts
    ; Walk the linked list of files and add currentFile to the end.
L1: stq ptr1
    ldz #EDITFILE::nextFile
    neg
    neg
    nop
    lda (ptr1),z
    jsr isQZero         ; Is the next file null?
    bne L1              ; Branch if not
    ; The next file is null, so set current file and exit.
    ldz #EDITFILE::nextFile+3
    ldx #3
:   lda currentFile,x
    nop
    sta (ptr1),z
    dez
    dex
    bpl :-
    rts
.endproc
