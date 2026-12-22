;
; filescreen.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; showFileScreen routine

.include "editor.inc"
.include "zeropage.inc"
.include "4510macros.inc"
.include "asmlib.inc"

FILES_PER_PAGE = 9

.export showFileScreen, setScrLayout
.export dsLeft, dsRight, dsWidth, dsCentre, dsPanes

.import editorSetStatusMsg, editorRefreshScreen, editorReadKey, editorSetDefaultStatusMessage
.import showDirScreen, editorNewFile, clearScreen, renderCursor, drawPromptText
.import petsciiToScreenCode, firstFile, editorSetAllRowsDirty, setScreenColorToForeground
.import updateStatusBarFilename, anyDirtyRows, fileClose, editorHandleFileSave
.import editorHandleFileSaveAs, calcScreenPtr, pagerows, clearRowColor
.import closeEditBuf, editorHandleWorkDisk, screencols

.bss

fileCount: .res 1
fileRangeLow: .res 1
fileRangeHigh: .res 1
intBuf: .res 7

; The two screens' columns at this width (setScrLayout): one entry of
; scrLayout. The file screen's box and the directory screen's panes are
; narrower at 40 columns, and the directory screen has one pane.
fsLeft: .res 1              ; The box's left edge
fsRight: .res 1             ; Its right edge
fsWidth: .res 1             ; The columns between them
fsList: .res 1              ; A file's "*", then its number two after it
fsHeader: .res 1            ; The header's column
fsCount: .res 1             ; "n files open"
dsLeft: .res 1              ; The left pane's left edge
dsRight: .res 1             ; The right edge of the last pane
dsWidth: .res 1             ; The columns between them
dsCentre: .res 1            ; The status row's centre
dsPanes: .res 1             ; The panes: 2, or 1 at 40 columns
LAYOUT_SIZE = 11

.segment "SCRDATA"

fileScreenPrompt: .byte "O=Open, S=Save, A=Save As, N=New, C=Close, M=Active, $=Dir, "
    .byte "W=Work disk, ", $5f, "=Back", $0
.assert * - fileScreenPrompt <= DEFAULT_COLS, error, "statusmsg holds 79"
; The rest are in the help file
fileScreenPrompt40: .byte "O:Open S:Save A:As N:New C:Close ", $5f, ":Back", $0
.assert * - fileScreenPrompt40 <= 41, error, "the prompt is wider than 40"
; In the order of the BSS from fsLeft, at 80 columns and then 40
scrLayout:
    .byte 4, 74, 69, 7, 24, 32, 4, 72, 67, 38, 2
    .byte 2, 37, 34, 3, 5, 13, 2, 36, 33, 19, 1
.assert * - scrLayout = LAYOUT_SIZE * 2, error, "scrLayout's entries"
fileScreenHeader: .asciiz "Open Files (* = Current File)"
footerPrompt1: .asciiz "Type number to switch to file"
footerPrompt2: .byte $5f, "  Return to Editor", $0
filePrompt: .asciiz "file"
sOpenPrompt: .byte "s"      ; "s open", or " open" for one file
openPrompt: .asciiz " open"
noFilesOpen: .asciiz "No files open"
noFilename: .asciiz "No filename"
showingFilesPrompt: .asciiz "Showing files "
arrowsPrompt: .asciiz "Left / right arrows to see more files"
dashPrompt: .asciiz " - "
modifiedStr: .asciiz " (modified)"

.segment "SCRCODE"

.proc showFileScreen
    jsr closeEditBuf        ; The current file may change
    jsr setScrLayout
    lda #<fileScreenPrompt
    ldx #>fileScreenPrompt
    ldy dsPanes
    dey
    bne :+                  ; Branch at 80 columns
    lda #<fileScreenPrompt40
    ldx #>fileScreenPrompt40
:   jsr editorSetStatusMsg
    jsr editorRefreshScreen
L1: jsr editorReadKey
    cmp #CH_BACKARROW
    bne :+
    jsr editorSetDefaultStatusMessage
    jmp editorRefreshScreen
:   cmp #'$'
    bne :+
    jmp showDirScreen
:   cmp #'n'
    bne :+
    jmp editorNewFile
:   cmp #'o'
    bne :+
    jmp showDirScreen
:   cmp #'m'
    bne :+
    jmp showActiveFiles
:   cmp #'s'
    bne :+
    jsr editorHandleFileSave
    jsr editorSetDefaultStatusMessage
    jmp editorRefreshScreen
:   cmp #'c'
    bne :+
    jsr handleFileClose
    jsr editorSetDefaultStatusMessage
    jmp editorRefreshScreen
:   cmp #'a'
    bne :+
    jsr editorHandleFileSaveAs
    jsr editorSetDefaultStatusMessage
    jmp editorRefreshScreen
:   cmp #'w'
    bne :+
    jmp editorHandleWorkDisk
:   jmp L1
.endproc

.proc showActiveFiles
    jsr renderFileScreenOutline
    jsr countActiveFiles
    ; Set the low and high file for the first page
    lda #1
    sta fileRangeLow
    lda #FILES_PER_PAGE
    cmp fileCount
    bcc :+
    lda fileCount
:   sta fileRangeHigh
    ; "n files open" in the box's last row
    lda pagerows
    sec
    sbc #9
    tay
    ldz fsCount
    lda fileCount               ; Any files open?
    bne L0                      ; Branch if so
    jsr calcScreenPtr
    lda #<noFilesOpen
    ldx #>noFilesOpen
    jsr drawPromptText
    bra L1
L0: jsr fsNumAt
    inz
    lda #<filePrompt
    ldx #>filePrompt
    jsr drawPromptText
    lda #<openPrompt
    ldx #>openPrompt
    ldy fileCount
    dey
    beq :+                      ; Branch if one file
    lda #<sOpenPrompt
    ldx #>sOpenPrompt
:   jsr drawPromptText
    ; If there are more files than will fit on the one page,
    ; show pagination prompts as well
    lda fileCount
    cmp #FILES_PER_PAGE+1
    bcc L1
    lda pagerows
    sec
    sbc #4
    ldx #<arrowsPrompt
    ldy #>arrowsPrompt
    jsr fsFooter
L1: jsr showFilePage
L2: jsr editorReadKey
    cmp #CH_CURS_RIGHT
    bne :+
    jsr handleCursorRight
    bra L1
:   cmp #CH_CURS_LEFT
    bne :+
    jsr handleCursorLeft
    bra L1
:   cmp #'1'
    bcc :+
    cmp #'9'+1
    bcs :+
    ; Ignore the number if the page has no file with it
    pha
    sec
    sbc #'1'
    clc
    adc fileRangeLow        ; The file's number
    cmp fileRangeHigh
    beq NK
    bcc NK
    pla
    bra L2
NK: pla
    jsr handleFileNumberKey
    rts
:   cmp #CH_BACKARROW
    bne :+
    jsr editorSetDefaultStatusMessage
    lda #1
    sta anyDirtyRows
    jsr editorSetAllRowsDirty
    jsr clearScreen
    jmp editorRefreshScreen
:   bra L2
.endproc

.proc handleCursorLeft
    lda fileRangeLow
    cmp #1                  ; Already at the first page?
    beq DN                  ; Branch if so
    sec
    sbc #FILES_PER_PAGE
    sta fileRangeLow
    clc
    adc #FILES_PER_PAGE-1
    sta fileRangeHigh
DN: rts
.endproc

.proc handleCursorRight
    lda fileRangeHigh
    cmp fileCount           ; Already at the last page?
    beq DN                  ; Branch if so
    lda fileRangeLow
    clc
    adc #FILES_PER_PAGE
    sta fileRangeLow
    lda fileRangeHigh
    clc
    adc #FILES_PER_PAGE
    cmp fileCount           ; Is the high range file > file count?
    bcc :+
    lda fileCount
:   sta fileRangeHigh
DN: rts
.endproc

.proc handleFileClose
    ldq currentFile
    jsr isQZero
    beq DN
    clc
    jsr renderCursor
    jsr fileClose
    jsr clearScreen
    lda #1
    sta anyDirtyRows
    jsr editorSetAllRowsDirty
    jsr editorSetDefaultStatusMessage
    jsr updateStatusBarFilename
DN: rts
.endproc

.proc handleFileNumberKey
    sec
    sbc #'1'
    pha
    jsr getFirstFileForPage
    pla
    sta tmp1
:   lda tmp1
    beq L1
    ldz #EDITFILE::nextFile
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    dec tmp1
    bne :-
L1: ldq ptr1
    stq currentFile
    lda #1
    sta anyDirtyRows
    jsr editorSetDefaultStatusMessage
    jsr updateStatusBarFilename
    jsr editorSetAllRowsDirty
    rts
.endproc

; This routine clears the file area: the box's rows from the 4th
.proc clearFileArea
    ldy #4
L1: phy
    jsr calcScreenPtr
    ldx fsWidth                 ; clear inside the box
    ldz fsLeft
    inz
    lda #' '
L2: nop
    sta (ptr4),z
    inz
    dex
    bne L2
    ply
    iny
    cpy #4+FILES_PER_PAGE
    bne L1
    rts
.endproc

; This routine renders the files for the current page
.proc showFilePage
    jsr clearFileArea
    lda fileCount
    cmp #FILES_PER_PAGE+1
    bcc L0                      ; Branch if count <= FILES_PER_PAGE
    ; "Showing files 1 - 9"
    lda pagerows
    sec
    sbc #5
    sta tmp4                    ; tmp4 is the row (writeInt16 keeps it)
    ldx #<showingFilesPrompt
    ldy #>showingFilesPrompt
    jsr fsFooter
    lda fileRangeLow
    ldy tmp4
    jsr fsNumAt
    lda #<dashPrompt
    ldx #>dashPrompt
    jsr drawPromptText
    lda fileRangeHigh
    ldy tmp4
    jsr fsNumAt
    ; Clear a few extra spaces on the row
    ldx #5
    lda #' '
:   nop
    sta (ptr4),z
    inz
    dex
    bne :-

L0: ; Set ptr1 to the first file on the current page
    jsr getFirstFileForPage
    lda #4                      ; Start at 4th row of screen
    sta tmp2                    ; tmp2 is the row
    lda #1
    sta tmp1                    ; tmp1 is file counter for current page
L1: ldq ptr1
    jsr isQZero
    lbeq DN
    ldy tmp2
    jsr calcScreenPtr           ; ptr4 is the row in screen RAM
    ldq currentFile
    cpq ptr1
    bne L2
    ldz fsList
    lda #'*'
    nop
    sta (ptr4),z
L2: ldz fsList
    inz
    inz
    lda tmp1
    clc
    adc #'0'
    nop
    sta (ptr4),z
    inz
    lda #':'
    nop
    sta (ptr4),z
    inz
    inz
    stz tmp4                ; screen column index in tmp4
    ldz #EDITFILE::filename
    stz tmp3                ; filename index in tmp3
    ; Check if filename is empty
    nop
    lda (ptr1),z
    bne L3                  ; Branch if filename is not empty
    ldz tmp4
    lda #<noFilename
    ldx #>noFilename
    jsr drawPromptText
    stz tmp4
    bra L4
L3: ldz tmp3
    nop
    lda (ptr1),z
    beq L4
    jsr petsciiToScreenCode
    ldz tmp4
    nop
    sta (ptr4),z
    inc tmp3
    inc tmp4
    bne L3
L4: ldz #EDITFILE::dirty
    nop
    lda (ptr1),z
    beq L5
    ldz tmp4
    lda #<modifiedStr
    ldx #>modifiedStr
    jsr drawPromptText
L5: inc tmp1
    lda tmp1
    cmp #FILES_PER_PAGE+1
    beq DN
    ldz #EDITFILE::nextFile
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    inc tmp2
    lbra L1
DN: rts
.endproc

; This routine draws the number in A at row Y and column Z, and leaves Z
; after it
.proc fsNumAt
    phy
    phz
    sta intOp1
    lda #0
    sta intOp1+1
    lda #<intBuf
    ldx #>intBuf
    jsr writeInt16
    plz
    ply
    jsr calcScreenPtr
    lda #<intBuf
    ldx #>intBuf
    jmp drawPromptText
.endproc

; This routine draws the string in X/Y at row A, column 3, and leaves Z
; after it
.proc fsFooter
    phy
    phx
    tay
    jsr calcScreenPtr
    pla
    plx
    ldz #3
    jmp drawPromptText
.endproc

; This routine locates the pointer to the EDITFILE structure
; for the first file for a page. It leaves it ptr1.
.proc getFirstFileForPage
    lda #1
    sta tmp1                    ; tmp1 is file number
    neg
    neg
    lda firstFile
    neg
    neg
    sta ptr1
:   lda tmp1
    cmp fileRangeLow
    beq :+
    ldz #EDITFILE::nextFile
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    inc tmp1
    bne :-
:   rts
.endproc

; This routine counts the number of open files and
; stores it in fileCount.
.proc countActiveFiles
    ldq firstFile           ; Copy firstFile to ptr1
    stq ptr1
    lda #0
    sta tmp1                ; tmp1 is count of files
L1: ldq ptr1
    jsr isQZero
    beq L2
    inc tmp1
    ldz #EDITFILE::nextFile
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    bra L1
L2: lda tmp1
    sta fileCount
    rts
.endproc

; This routine renders the file screen outline, including the borders
; and instructional text.
.proc renderFileScreenOutline
    clc
    jsr renderCursor        ; Clear the cursor
    jsr clearScreen
    jsr setScreenColorToForeground

    ; The sides of every row to the bottom border, then the borders and
    ; dividers over them
    lda pagerows
    sec
    sbc #8
    sta tmp2                ; tmp2 is the bottom border's row
    ldy #0
:   phy
    jsr fsSides
    ply
    iny
    cpy tmp2
    bne :-
    ldy #0
    lda #CH_UL_CORNER
    ldx #CH_UR_CORNER
    jsr fsHoriz
    ldy #2                  ; Under the header
    jsr fsDivider
    ldy tmp2                ; Above the last row
    dey
    dey
    jsr fsDivider
    ldy tmp2
    lda #CH_LL_CORNER
    ldx #CH_LR_CORNER
    jsr fsHoriz

    ; The header
    ldy #1
    jsr calcScreenPtr
    ldz fsHeader
    lda #<fileScreenHeader
    ldx #>fileScreenHeader
    jsr drawPromptText

    ; The footer prompts
    lda pagerows
    sec
    sbc #6
    ldx #<footerPrompt1
    ldy #>footerPrompt1
    jsr fsFooter
    lda pagerows
    sec
    sbc #2
    ldx #<footerPrompt2
    ldy #>footerPrompt2
    jmp fsFooter
.endproc

; This routine draws the box's sides on row Y
.proc fsSides
    jsr calcScreenPtr
    lda #CH_VERT_LINE
    ldz fsLeft
    nop
    sta (ptr4),z
    ldz fsRight
    nop
    sta (ptr4),z
    rts
.endproc

; This routine draws a divider across the box on row Y
.proc fsDivider
    lda #CH_LEFT_TEE
    ldx #CH_RIGHT_TEE
    ; Fall through
.endproc

; This routine draws a line across the box on row Y, with A at its left
; edge and X at its right
.proc fsHoriz
    phx
    pha
    jsr calcScreenPtr
    ldz fsLeft
    pla
    nop
    sta (ptr4),z
    inz
    ldx fsWidth
    lda #CH_HORIZ_LINE
:   nop
    sta (ptr4),z
    inz
    dex
    bne :-
    pla
    nop
    sta (ptr4),z
    rts
.endproc

; This routine sets fsLeft to dsPanes from scrLayout for screencols.
.proc setScrLayout
    ldx #0
    lda screencols
    cmp #DEFAULT_COLS
    beq :+
    ldx #LAYOUT_SIZE
:   ldy #0
:   lda scrLayout,x
    sta fsLeft,y
    inx
    iny
    cpy #LAYOUT_SIZE
    bne :-
    rts
.endproc
