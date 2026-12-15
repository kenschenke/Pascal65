;
; tests8.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Editor tests: the line of the entry the build line shows is highlighted
; (calcBuildHighlight in buildnav.s, editorDrawRows in screen.s). Every
; column of its row is reversed, in the theme's error or warning color
; (COLOR_* in tests.inc). The cursor on it is reversed in the cursor color,
; as it is elsewhere.
;
; The disk's files are in the order OPENFILE gives: hello.txt (2 lines) is
; row 2 and lines200.txt (lines "1" to "200") row 3. Neither is a Pascal
; file, so their text is in the UI color. With 25 rows there are 22 text
; rows.
;
; The cursor blinks while the editor waits for a key (editorWaitKey in
; keybuf.s). BLINK in a script stands for the blink's period passing.

.include "editor.inc"
.include "buildresult.inc"
.include "tests.inc"

.export tests

F9 = CH_F9
F11 = CH_F11
BLINK = CH_TEST_BLINK

.data

tests:
    .addr errorLine, warningLine, cursorLeaves, scrolledOff, scrolledBack
    .addr typing, noFile, otherFile, rows50, cursorRight, cursorBack
    .addr lineAdded, lineDeleted, lineCountBack, staleThenNext
    .addr blinkOff, blinkOn, blinkKey, blinkError, blinkSelect, blinkNoFile
    .addr scrollKeyword, scrollKwEdit
    .addr 0

; The key scripts

KEYS

; lines200.txt, then the first entry: line 10
keysFirst:
    OPENFILE 3
    .byte F11, 0

; On to the second: line 12, a warning
keysSecond:
    OPENFILE 3
    .byte F11, F11, 0

keysLeave:
    OPENFILE 3
    .byte F11, DOWN, 0

; Line 10 scrolls off the top
keysOff:
    OPENFILE 3
    .byte F11
    .repeat 25
        .byte DOWN
    .endrep
    .byte 0

; And back to the top row
keysBack:
    OPENFILE 3
    .byte F11
    .repeat 25
        .byte DOWN
    .endrep
    .repeat 25
        .byte UP
    .endrep
    .byte 0

; An edit in the line keeps it highlighted
keysTyping:
    OPENFILE 3
    .byte F11, "x", 0

; hello.txt's line 1, then an entry with no file
keysNoFile:
    OPENFILE 2
    .byte F11, F11, 0

; lines200.txt's line 5, then hello.txt is opened
keysOther:
    OPENFILE 3
    .byte F11
    OPENFILE 2
    .byte 0

keysRows50:
    .byte ESC, "5", F11, 0

; Along the line and back
keysRight:
    OPENFILE 3
    .byte F11, RIGHT, 0

keysRightBack:
    OPENFILE 3
    .byte F11, RIGHT, LEFT, 0

; A line is added after line 10
keysAdd:
    OPENFILE 3
    .byte F11, DOWN, CR, 0

; Line 11 is joined to line 10
keysDelete:
    OPENFILE 3
    .byte F11, DOWN, BS, 0

; A line is added and deleted again
keysAddDelete:
    OPENFILE 3
    .byte F11, DOWN, CR, BS, 0

; A line is added, then F11 goes to line 12
keysAddNext:
    OPENFILE 3
    .byte F11, DOWN, CR, F11, 0

; A blink erases the cursor, and the next draws it again
keysBlinkOff:
    OPENFILE 2
    .byte BLINK, 0

keysBlinkOn:
    OPENFILE 2
    .byte BLINK, BLINK, 0

; A key draws it again before the editor moves it
keysBlinkKey:
    OPENFILE 2
    .byte BLINK, RIGHT, 0

keysBlinkErr:
    OPENFILE 3
    .byte F11, BLINK, 0

; In a selection the cursor doesn't blink
keysBlinkSelect:
    OPENFILE 2
    .byte SELECT, RIGHT, BLINK, 0

; With no file there's no cursor, and the keys after are read
keysBlinkNoFile:
    NEWFILE
    .byte BACK, "c", BLINK, CTRL_X, BACK, "n", 0

; The tests

; A keyword in a Pascal line scrolled sideways (tests2.s) is colored
; where it is on the screen: drawn from the line (editorDrawRows) once
; typing the 114th character scrolls (the third step: cx 80, 97, 114),
; and from the edit buffer (renderBuffer) after a Backspace
.macro KWLINE
    NEWFILE
    .repeat 106
        .byte " "
    .endrep
    .byte "begin xx"
.endmacro

keysScrollKeyword:
    KWLINE
    .byte 0

keysScrollKwEdit:
    KWLINE
    .byte BS, 0

TEXT

errorLine:
    TEST "error line", keysFirst, F_SKIPLINES, 0, 9, 200, 0, buildLines
    CHKWORD EDITFILE::rowOff, 0
    CHKSCREEN 9, 0, "10 "
    CHKATTR 9, 0, 1, 1, COLOR_CURSOR
    CHKATTR 9, 1, 79, 1, COLOR_ERROR
    CHKATTR 8, 0, 80, 0, COLOR_UI
    CHKATTR 10, 0, 80, 0, COLOR_UI
    ENDTEST

; The old line is drawn again without the highlight
warningLine:
    TEST "warning line", keysSecond, F_SKIPLINES, 0, 11, 200, 0, buildLines
    CHKWORD EDITFILE::rowOff, 0
    CHKSCREEN 11, 0, "12 "
    CHKATTR 11, 0, 1, 1, COLOR_CURSOR
    CHKATTR 11, 1, 79, 1, COLOR_WARNING
    CHKATTR 9, 0, 80, 0, COLOR_UI
    ENDTEST

; Erasing the cursor reverses its character again
cursorLeaves:
    TEST "cursor leaves", keysLeave, F_SKIPLINES, 0, 10, 200, 0, buildLines
    CHKATTR 9, 0, 80, 1, COLOR_ERROR
    CHKATTR 10, 0, 1, 1, COLOR_CURSOR
    CHKATTR 10, 1, 79, 0, COLOR_UI
    ENDTEST

; No row is highlighted
scrolledOff:
    TEST "line scrolled off", keysOff, F_SKIPLINES, 0, 34, 200, 0, buildLines
    CHKWORD EDITFILE::rowOff, 13
    CHKSCREEN 0, 0, "14 "
    CHKATTR 0, 0, 80, 0, COLOR_UI
    CHKATTR 9, 0, 80, 0, COLOR_UI
    CHKATTR 20, 0, 80, 0, COLOR_UI
    ENDTEST

scrolledBack:
    TEST "line scrolled back", keysBack, F_SKIPLINES, 0, 9, 200, 0, buildLines
    CHKWORD EDITFILE::rowOff, 9
    CHKSCREEN 0, 0, "10 "
    CHKATTR 0, 0, 1, 1, COLOR_CURSOR
    CHKATTR 0, 1, 79, 1, COLOR_ERROR
    CHKATTR 1, 0, 80, 0, COLOR_UI
    ENDTEST

typing:
    TEST "typing in the line", keysTyping, F_SKIPLINES, 1, 9, 200, 0, buildLines
    CHKLINE 9, "x10"
    CHKSCREEN 9, 0, "x10 "
    CHKATTR 9, 0, 1, 1, COLOR_ERROR
    CHKATTR 9, 1, 1, 1, COLOR_CURSOR
    CHKATTR 9, 2, 78, 1, COLOR_ERROR
    ENDTEST

; The editor doesn't move, but the highlight goes
noFile:
    TEST "entry with no file", keysNoFile, 0, 0, 0, 2, 2, buildNoFile
    .asciiz "hello"
    .asciiz "world"
    CHKBUILD BUILDRESULT::current, 1
    CHKATTR 0, 0, 1, 1, COLOR_CURSOR
    CHKATTR 0, 1, 79, 0, COLOR_UI
    ENDTEST

otherFile:
    TEST "entry in another file", keysOther, 0, 0, 0, 2, 2, buildLines5
    .asciiz "hello"
    .asciiz "world"
    CHKNAME "hello.txt"
    CHKFILES 2
    CHKBUILD BUILDRESULT::current, 0
    CHKATTR 0, 1, 79, 0, COLOR_UI
    CHKATTR 1, 0, 80, 0, COLOR_UI
    ENDTEST

; Line 100 is row 23 of 47
rows50:
    TEST "50 rows", keysRows50, F_SKIPLINES, 0, 99, 200, 0, buildLines100
    CHKWORD EDITFILE::rowOff, 76
    CHKSCREEN 23, 0, "100 "
    CHKATTR 23, 0, 1, 1, COLOR_CURSOR
    CHKATTR 23, 1, 79, 1, COLOR_ERROR
    CHKATTR 22, 0, 80, 0, COLOR_UI
    CHKATTR 24, 0, 80, 0, COLOR_UI
    ENDTEST

; The cursor keeps its color as it moves along the line, and the cell it
; leaves goes back to the error color
cursorRight:
    TEST "cursor right", keysRight, F_SKIPLINES, 1, 9, 200, 0, buildLines
    CHKATTR 9, 0, 1, 1, COLOR_ERROR
    CHKATTR 9, 1, 1, 1, COLOR_CURSOR
    CHKATTR 9, 2, 78, 1, COLOR_ERROR
    ENDTEST

cursorBack:
    TEST "cursor back", keysRightBack, F_SKIPLINES, 0, 9, 200, 0, buildLines
    CHKATTR 9, 0, 1, 1, COLOR_CURSOR
    CHKATTR 9, 1, 79, 1, COLOR_ERROR
    ENDTEST

; Adding or deleting a line may move the entry's line, so the highlight
; goes, even when the change is after the line
lineAdded:
    TEST "line added", keysAdd, F_SKIPLINES, 0, 11, 201, 0, buildLines
    CHKLINE 10, ""
    CHKBUILD BUILDRESULT::hlState, BUILD_HL_STALE
    CHKATTR 9, 0, 80, 0, COLOR_UI
    CHKATTR 11, 0, 1, 1, COLOR_CURSOR
    CHKATTR 11, 1, 79, 0, COLOR_UI
    ENDTEST

lineDeleted:
    TEST "line deleted", keysDelete, F_SKIPLINES, 2, 9, 199, 0, buildLines
    CHKLINE 9, "1011"
    CHKBUILD BUILDRESULT::hlState, BUILD_HL_STALE
    CHKATTR 9, 0, 2, 0, COLOR_UI
    CHKATTR 9, 2, 1, 1, COLOR_CURSOR
    CHKATTR 9, 3, 77, 0, COLOR_UI
    ENDTEST

; The count is back, but the highlight stays gone
lineCountBack:
    TEST "line count back", keysAddDelete, F_SKIPLINES, 0, 10, 200, 0, buildLines
    CHKBUILD BUILDRESULT::hlState, BUILD_HL_STALE
    CHKATTR 9, 0, 80, 0, COLOR_UI
    CHKATTR 10, 0, 1, 1, COLOR_CURSOR
    CHKATTR 10, 1, 79, 0, COLOR_UI
    ENDTEST

; Going to an entry highlights again
staleThenNext:
    TEST "stale, then next", keysAddNext, F_SKIPLINES, 0, 11, 201, 0, buildLines
    CHKBUILD BUILDRESULT::hlState, BUILD_HL_KEPT
    CHKWORD EDITFILE::rowOff, 0
    CHKSCREEN 11, 0, "11 "
    CHKATTR 11, 0, 1, 1, COLOR_CURSOR
    CHKATTR 11, 1, 79, 1, COLOR_WARNING
    CHKATTR 9, 0, 80, 0, COLOR_UI
    ENDTEST

; The erased cursor leaves its character as it was
blinkOff:
    TEST "blink erases", keysBlinkOff, 0, 0, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKATTR 0, 0, 80, 0, COLOR_UI
    ENDTEST

blinkOn:
    TEST "blink draws", keysBlinkOn, 0, 0, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKATTR 0, 0, 1, 1, COLOR_CURSOR
    CHKATTR 0, 1, 79, 0, COLOR_UI
    ENDTEST

blinkKey:
    TEST "key after a blink", keysBlinkKey, 0, 1, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKATTR 0, 0, 1, 0, COLOR_UI
    CHKATTR 0, 1, 1, 1, COLOR_CURSOR
    CHKATTR 0, 2, 78, 0, COLOR_UI
    ENDTEST

; On the highlighted line the erased cursor is reversed again
blinkError:
    TEST "blink, error line", keysBlinkErr, F_SKIPLINES, 0, 9, 200, 0, buildLines
    CHKATTR 9, 0, 80, 1, COLOR_ERROR
    ENDTEST

; The frames are dropped, not typed
blinkSelect:
    TEST "no blink in a selection", keysBlinkSelect, 0, 1, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKATTR 0, 1, 1, 1, COLOR_CURSOR
    ENDTEST

blinkNoFile:
    TEST "no blink with no file", keysBlinkNoFile, F_NOFILE, 0, 0, 0, 0
    CHKFILES 0
    ENDTEST

; The build results

buildLines:
    BUILD BUILD_FAILED, 1, 1, BUILD_SUMMARY
    BFILE "lines200.txt"
    BENTRY BUILD_ERROR, 0, 10, msgError
    BENTRY BUILD_WARNING, 0, 12, msgWarning
    ENDBUILD

buildLines5:
    BUILD BUILD_FAILED, 1, 0, BUILD_SUMMARY
    BFILE "lines200.txt"
    BENTRY BUILD_ERROR, 0, 5, msgError
    ENDBUILD

buildLines100:
    BUILD BUILD_FAILED, 1, 0, BUILD_SUMMARY
    BFILE "lines200.txt"
    BENTRY BUILD_ERROR, 0, 100, msgError
    ENDBUILD

buildNoFile:
    BUILD BUILD_FAILED, 1, 1, BUILD_SUMMARY
    BFILE "hello.txt"
    BENTRY BUILD_ERROR, 0, 1, msgError
    BENTRY BUILD_WARNING, BUILD_FILE_UNKNOWN, 5, msgWarning
    ENDBUILD

scrollKeyword:
    TEST "scrolled keyword", keysScrollKeyword, F_PASCAL, 114, 0, 0, 1
    .repeat 106
        .byte " "
    .endrep
    .asciiz "begin xx"
    CHKBYTE EDITFILE::colOff, 41
    CHKSCREEN 0, 65, "begin xx"
    CHKATTR 0, 65, 5, 0, COLOR_KEYWORD
    CHKATTR 0, 73, 1, 1, COLOR_CURSOR
    ENDTEST

scrollKwEdit:
    TEST "scrolled keyword, editing", keysScrollKwEdit, F_PASCAL, 113, 0, 0, 1
    .repeat 106
        .byte " "
    .endrep
    .asciiz "begin x"
    CHKBYTE EDITFILE::colOff, 41
    CHKSCREEN 0, 65, "begin x  "
    CHKATTR 0, 65, 5, 0, COLOR_KEYWORD
    CHKATTR 0, 72, 1, 1, COLOR_CURSOR
    CHKATTR 0, 73, 1, 0, COLOR_UI
    ENDTEST

msgError: .asciiz "an error"
msgWarning: .asciiz "a warning"
