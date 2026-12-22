;
; editor.inc
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Editor Definitions

; The longest line the editor holds is MAX_LINE_LENGTH, the compiler's.
.include "linelen.inc"

; A line longer than the screen scrolls sideways (EDITFILE::colOff). When
; the cursor leaves the screen, colOff moves this far past it, so typing
; along a long line doesn't redraw the screen for every character.
HSCROLL_STEP = 16
EDITOR_LOOP_CONTINUE = 0
EDITOR_LOOP_QUIT = 1
EDITOR_LOOP_COMPILE = 2
EDITOR_LOOP_RUN = 3
EDITOR_LOOP_DEBUG = 4
EDITOR_LOOP_THEME = 5
EDITOR_LOOP_REBUILD = 6         ; compile, every unit too (Rebuild all)
EDITOR_LOOP_WORKDISK = 7        ; the work disk dialog (wdDialog)

DEFAULT_COLS = 80
DEFAULT_ROWS = 25
; The screen modes (setScreenMode in screen.s; screenModes there gives each
; one's columns and rows). The mode lasts from one editorRun to the next in
; EDITORCTX::screenMode, and across a run in the state file (editorstate.s).
; 0 is the default, so a zeroed context is 80 by 25. The KERNAL has no 40
; by 50 mode.
SCREENMODE_80X25 = 0
SCREENMODE_80X50 = 1
SCREENMODE_40X25 = 2
SCREENMODE_LAST = 2

; The state file's first byte (zzstate, editorstate.s): version 1. The file
; before it began with the number of open files, which never reaches $81,
; so an old file isn't taken for this version.
STATE_VERSION = $81
; The status bar: the filename and "*" in columns 0 to 17, then "R/O", the
; disk the file is from (with a work disk), "C:" and the column, three
; digits and a space, then "R:" and the row, up to five digits. These are
; the columns at 80; STATUSCOL40_* are at 40. setupScreen copies the
; screen's set to statusCols (STATUSCOLS).
STATUSCOL_RO = 57
STATUSCOL_DISK = 50         ; "Work" or "System"
STATUSCOL_X_LABEL = 66
STATUSCOL_Y_LABEL = 73
STATUSCOL40_RO = 18
STATUSCOL40_DISK = 22       ; "Wrk" or "Sys"
STATUSCOL40_X_LABEL = 26
STATUSCOL40_Y_LABEL = 32

.struct STATUSCOLS
    ro      .byte
    disk    .byte
    xLabel  .byte           ; The number is two columns after its label
    yLabel  .byte
    diskLen .byte           ; The disk label's length
    diskOff .byte           ; Its first label's offset in diskLabels
.endstruct

CTRL_B = 2
CH_WHITE = 5
CTRL_E = 5
CH_TAB = 9
CTRL_J = 10
CTRL_K = 11
CH_ENTER = 13
CH_LOWERCASE = 14
CTRL_N = 14
CTRL_P = 16
CH_CURS_DOWN = 17
CH_REVERSE_ON = 18
CH_HOME = 19
CH_BACKSPACE = 20
CTRL_U = 21
CTRL_V = 22
CTRL_W = 23
CTRL_X = 24
CTRL_Y = 25
CH_ESC = 27
CH_CURS_RIGHT = 29
CH_HELP = 31
CH_DOUBLE_QUOTE = 34
CH_CLEAR = 93
CH_BACKARROW = 95
CH_ORANGE = 129
CH_CURS_UP = 145
CH_REVERSE_OFF = 146
CH_CLRSCR = 147
CH_INS = 148
CH_CURS_LEFT = 157
CH_F1 = 241
CH_F2 = 242
CH_F3 = 243
CH_F4 = 244
CH_F5 = 245
CH_F7 = 247
CH_F8 = 248                 ; Rebuild all
CH_F9 = 249                 ; Previous build entry
CH_F10 = 250                ; Debug (debug builds)
CH_F11 = 251                ; Next build entry
; editorReadKey turns these Esc commands into codes of their own, which
; the keyboard ($D610) doesn't send: it sends F10 to F14 as $FA to $FE.
; A key from the keyboard in this range is dropped.
CH_ESC_FIRST = $80
CH_DELETE_SOL = $80
CH_DELETE_EOL = $82
CH_25_ROWS = $83
CH_50_ROWS = $84
CH_40_COLS = $85
CH_ESC_LAST = $85

; In an editortest key script, BLINK_FRAMES frames pass while editorWaitKey
; waits (keybuf.s). The test build only; no test types the key it is.
CH_TEST_BLINK = $e0

; These are screen codes, not PETSCII
CH_UL_CORNER = 112
CH_HORIZ_LINE = 64
CH_UPPER_TEE = 114
CH_UR_CORNER = 110
CH_VERT_LINE = 93
CH_LEFT_TEE = 107
CH_BOTTOM_TEE = 113
CH_RIGHT_TEE = 115
CH_LL_CORNER = 109
CH_LR_CORNER = 125

SYNTAXHL_NUMBER = 1
SYNTAXHL_KEYWORD = 2
SYNTAXHL_STRING = 3
SYNTAXHL_COMMENT = 4
SYNTAXHL_OPERATOR = 5
SYNTAXHL_IDENTIFIER = 6
SYNTAXHL_CURSOR = 7
SYNTAXHL_FOREGROUND = 8
SYNTAXHL_BACKGROUND = 9
SYNTAXHL_ERROR = 10         ; error highlight
SYNTAXHL_WARNING = 11       ; warning highlight

THEME_COLORS = 11           ; colors in a theme
THEME_COLOR_SIZE = 4        ; palette index, red, green, blue
THEME_NAME_SIZE = 16
THEME_SIZE = THEME_NAME_SIZE + THEME_COLORS * THEME_COLOR_SIZE  ; on disk
; A buffer of a theme's VIC colors (loadDefaultTheme, copyThemeColors),
; indexed by SYNTAXHL_*. Byte 0 is unused.
THEME_BUFSIZE = THEME_COLORS + 1

; What the editor app passes to editorRun in A/X. The overlay copies the
; theme colors and keeps the pointer to the build result (BUILDRESULT in
; buildresult.inc), which lives in the app and outlasts the overlay. The
; editor starts in screenMode and writes each change of mode back to it
; (setScreenMode), so the next editorRun starts in the mode this one left.
.struct EDITORCTX
    themeColors .res ::THEME_BUFSIZE    ; indexed by SYNTAXHL_*
    buildResult .word               ; pointer to BUILDRESULT
    screenMode .byte                ; SCREENMODE_*
.endstruct

; The theme file (themefile.s). Version 1 starts with the marker, the
; version and the selected theme number. Version 0, the old file, starts
; with the selected theme number, which is never the marker, and its
; themes have only the colors up to SYNTAXHL_BACKGROUND.
THEME_MARKER = $FF
THEME_VERSION = 1
THEME_COLORS_V0 = 9
THEME_SIZE_V0 = THEME_NAME_SIZE + THEME_COLORS_V0 * THEME_COLOR_SIZE

; Syntax highlighting character codes
.enum
    shLetter
    shDigit
    shSpecial
    shQuote
    shWhiteSpace
    shDollar
    shHash
    shPercent
    shError
.endenum

.struct EDITFILE
    nextFile .dword         ; Pointer to the next EDITFILE record
    cx .byte                ; cursor X
    cy .word                ; cursor Y
    rowOff .word            ; top row on screen
    colOff .byte            ; left-most column on screen
    firstLine .dword        ; pointer to first line in file
    numLines .word          ; # of lines in file
    readOnly .byte          ; non-zero if file is read-only
    dirty .byte             ; non-zero if file is modified
    isPascal .byte          ; non-zero if the file is a Pascal source file
    filename .res 17        ; null-terminated filename
    inSelection .byte       ; non-zero if text is selected
    selectionY .word        ; anchor point Y for selection
    startHY .word           ; start of selection for highlighting
    endHY .word             ; end of selection for highlighting
    device .byte            ; device the file was read from (work by default)
.endstruct

.struct EDITLINE
    buffer .dword           ; Pointer to buffer containing line text
    syntaxHL .dword         ; Pointer to buffer containing syntax highlighting
    length .byte            ; Number of characters used in buffer
    capacity .byte          ; Size of buffer
    dirty .byte             ; Non-zero if line needs to be re-rendered
    continuedComment .byte  ; Non-zero if the line starts with a continued multi-line comment
    next .dword             ; Pointer to next line or null
.endstruct

.struct DIRENT
    filename .res 16        ; space-filled, not null-terminated
    blocks .res 3           ; number of blocks on disk in PETSCII, space-filled
    type .res 3             ; space-filled file type - SEQ, PRG, etc
    next .res 4             ; pointer to next file in directory or NULL
.endstruct

.struct THEME
    name .res ::THEME_NAME_SIZE ; space-filled, not null-terminated
    ; Each theme consists of THEME_COLORS colors.
    ; Each color needs four bytes: color index, red, green, and blue.
    ;    The red, green, and blue values are 0-15
    ;    The index is 0-31.
    ; The colors are stored in SYNTAXHL_* order:
    ;    SYNTAXHL_NUMBER
    ;    SYNTAXHL_KEYWORD
    ;    SYNTAXHL_STRING
    ;    SYNTAXHL_COMMENT
    ;    SYNTAXHL_OPERATOR
    ;    SYNTAXHL_IDENTIFIER
    ;    SYNTAXHL_CURSOR
    ;    SYNTAXHL_FOREGROUND (the UI color)
    ;    SYNTAXHL_BACKGROUND
    ;    SYNTAXHL_ERROR
    ;    SYNTAXHL_WARNING
    colors .res ::THEME_COLORS * ::THEME_COLOR_SIZE
    next .dword            ; For a linked list
.endstruct
