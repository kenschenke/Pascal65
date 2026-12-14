;
; tests2.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Editor tests: opening files, moving around a long file, syntax
; highlighting and scrolling a full line sideways (see tests.inc)

.include "editor.inc"
.include "tests.inc"

.export tests

.data

tests:
    .addr openHello, openNoEol, openPascal, ctrlE, ctrlB, pageDown
    .addr pageUp, pageDownEnd, scrollW, scrollV, ctrlWPastEnd, ctrlBEdit
    .addr ctrlEEdit, lineAfterLast, ctrlKAfterLast, rightAfterLast
    .addr rows50, commentEmpty, highlight, openLong, scrollType
    .addr scrollCtrlK, scrollCtrlJ, scrollSelect
    .addr scroll50
    .addr 0

; The key scripts

KEYS

keysOpenHello:
    OPENFILE 2
    .byte 0

; A file that doesn't end with a CR
keysOpenNoEol:
    OPENFILE 4
    .byte 0

keysOpenPascal:
    OPENFILE 5
    .byte 0

; lines200.txt has the lines 1 to 200. Ctrl+E goes to the bottom.
keysCtrlE:
    OPENFILE 3
    .byte CTRL_E, 0

; Ctrl+B goes to the top
keysCtrlB:
    OPENFILE 3
    .byte CTRL_E, CTRL_B, 0

; Ctrl+N and Esc Down page down
keysPageDown:
    OPENFILE 3
    .byte CTRL_N, ESC, DOWN, 0

; Ctrl+P and Esc Up page up
keysPageUp:
    OPENFILE 3
    .byte CTRL_N, CTRL_N, ESC, UP, 0

; Paging down stops at the end of the file
keysPageDownEnd:
    OPENFILE 3
    .repeat 10
        .byte CTRL_N
    .endrep
    .byte 0

; Ctrl+W and Esc W scroll down a line. Ctrl+V scrolls up a line, but not
; above the top.
keysScrollW:
    OPENFILE 3
    .byte CTRL_V, CTRL_W, ESC, "w", CTRL_V, 0

; Ctrl+V keeps the cursor on the screen
keysScrollV:
    OPENFILE 3
    .byte CTRL_N
    .repeat 21
        .byte DOWN
    .endrep
    .byte CTRL_V, 0

; Ctrl+W doesn't scroll past the end of the file
keysCtrlWPastEnd:
    NEWFILE
    .byte "a", CTRL_W, CTRL_W, 0

; Ctrl+B and Ctrl+E with a line in the edit buffer
keysCtrlBEdit:
    NEWFILE
    .byte "a", CR, "b", CTRL_B, "x", 0

keysCtrlEEdit:
    NEWFILE
    .byte "a", CR, "b", UP, "x", CTRL_E, "y", 0

; A file read from the disk can have the cursor on the line after its last
; line. Typing there adds a line.
keysLineAfterLast:
    OPENFILE 2
    .byte DOWN, CTRL_K, DOWN, "x", 0

keysCtrlKAfterLast:
    OPENFILE 2
    .byte CTRL_E, CTRL_K, "x", 0

keysRightAfterLast:
    OPENFILE 2
    .byte CTRL_E, RIGHT, "x", 0

; Esc 5 shows 50 rows, so a page is 47 lines. Esc 8 goes back to 25.
keysRows50:
    OPENFILE 3
    .byte ESC, "5", CTRL_N, ESC, "8", 0

; Deleting the last character of a line inside a comment. "(*" opens a
; comment that continues on the next line.
keysCommentEmpty:
    NEWFILE
    .byte "a", CR, "b", UP, HOME, "(*", DOWN, CTRL_K, BS, 0

; A line longer than the editor allows is cut off
keysOpenLong:
    OPENFILE 7
    .byte 0

; A full line (EDITOR_LINE_LENGTH, 80) puts the cursor after its last
; character in column 80, off the screen, so the text scrolls sideways
; (EDITFILE::colOff). It scrolls HSCROLL_STEP past the cursor, but never
; further than the cursor can go: colOff is at most 81 - 80 = 1. long.txt
; (OPENFILE 7) is cut to the digits 0 to 9 eight times.
keysScrollType:
    NEWFILE
    .repeat 8
        .byte "0123456789"
    .endrep
    .byte 0

; Ctrl+K goes to the line's end and Ctrl+J back to its start
keysScrollCtrlK:
    OPENFILE 7
    .byte CTRL_K, 0

keysScrollCtrlJ:
    OPENFILE 7
    .byte CTRL_K, CTRL_J, 0

; A selection reverses only the characters on the screen: from colOff to
; the line's end
keysScrollSelect:
    OPENFILE 7
    .byte CTRL_K, DOWN, LEFT, LEFT, SELECT, UP, 0

; With 50 rows, the screen is at $40800, which the edit buffer's row is
; drawn to
keysScroll50:
    OPENFILE 7
    .byte ESC, "5", CTRL_K, BS, BS, 0

keysHighlight:
    NEWFILE
    .byte "BEGIN abcdefghijklmnopq", CR
    .byte "'ab", CR
    .byte "$a %x $ .5 1e5 2.5e-3;", CR
    .byte "x//y", CR
    .byte "(a) a.b", 0

; The tests

TEXT

openHello:
    TEST "open a file", keysOpenHello, 0, 0, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKNAME "hello.txt"
    CHKFILES 1
    CHKBYTE EDITFILE::dirty, 0
    CHKBYTE EDITFILE::isPascal, 0
    CHKBYTE EDITFILE::readOnly, 0
    ENDTEST

openNoEol:
    TEST "open a file without a cr", keysOpenNoEol, 0, 0, 0, 1, 1
    .asciiz "abc"
    ENDTEST

openPascal:
    TEST "open a pascal file", keysOpenPascal, 0, 0, 0, 8, 8
    .asciiz "program p;"
    .asciiz "(* a"
    .asciiz "b *) x"
    .asciiz "var i: integer; // c"
    .asciiz "begin"
    .asciiz "i := $1f + %101 + 12.5e3;"
    .asciiz "writeln('it''s', 1..2, #65);"
    .asciiz "end."
    CHKBYTE EDITFILE::isPascal, 1
    CHKHL 0, "2222222865"
    CHKHL 1, "4444"
    CHKHL 2, "444486"
    CHKHL 3, "22286582222222584444"
    CHKHL 4, "22222"
    CHKHL 5, "6855811185811118581111115"
    CHKHL 6, "6666666533333335815515881155"
    CHKHL 7, "2225"
    ENDTEST

ctrlE:
    TEST "ctrl+e", keysCtrlE, F_SKIPLINES, 0, 200, 200, 0
    CHKWORD EDITFILE::rowOff, 179
    CHKLINE 199, "200"
    ENDTEST

ctrlB:
    TEST "ctrl+b", keysCtrlB, F_SKIPLINES, 0, 0, 200, 0
    CHKWORD EDITFILE::rowOff, 0
    ENDTEST

pageDown:
    TEST "page down", keysPageDown, F_SKIPLINES, 0, 44, 200, 0
    CHKWORD EDITFILE::rowOff, 44
    CHKLINE 44, "45"
    ENDTEST

pageUp:
    TEST "page up", keysPageUp, F_SKIPLINES, 0, 22, 200, 0
    CHKWORD EDITFILE::rowOff, 22
    ENDTEST

pageDownEnd:
    TEST "page down to the end", keysPageDownEnd, F_SKIPLINES, 0, 200, 200, 0
    CHKWORD EDITFILE::rowOff, 179
    ENDTEST

scrollW:
    TEST "scroll a line", keysScrollW, F_SKIPLINES, 0, 2, 200, 0
    CHKWORD EDITFILE::rowOff, 1
    ENDTEST

scrollV:
    TEST "scroll up a line", keysScrollV, F_SKIPLINES, 0, 42, 200, 0
    CHKWORD EDITFILE::rowOff, 21
    ENDTEST

ctrlWPastEnd:
    TEST "scroll past the end", keysCtrlWPastEnd, 0, 1, 0, 0, 1
    .asciiz "a"
    CHKWORD EDITFILE::rowOff, 0
    ENDTEST

ctrlBEdit:
    TEST "ctrl+b while editing", keysCtrlBEdit, 0, 1, 0, 1, 2
    .asciiz "xa"
    .asciiz "b"
    ENDTEST

ctrlEEdit:
    TEST "ctrl+e while editing", keysCtrlEEdit, 0, 1, 1, 1, 2
    .asciiz "ax"
    .asciiz "yb"
    ENDTEST

lineAfterLast:
    TEST "type after the last line", keysLineAfterLast, 0, 1, 2, 2, 3
    .asciiz "hello"
    .asciiz "world"
    .asciiz "x"
    ENDTEST

ctrlKAfterLast:
    TEST "ctrl+k after the last line", keysCtrlKAfterLast, 0, 1, 2, 2, 3
    .asciiz "hello"
    .asciiz "world"
    .asciiz "x"
    ENDTEST

rightAfterLast:
    TEST "right after the last line", keysRightAfterLast, 0, 1, 2, 2, 3
    .asciiz "hello"
    .asciiz "world"
    .asciiz "x"
    ENDTEST

rows50:
    TEST "50 rows", keysRows50, F_SKIPLINES, 0, 47, 200, 0
    CHKWORD EDITFILE::rowOff, 47
    ENDTEST

commentEmpty:
    TEST "empty line in a comment", keysCommentEmpty, F_PASCAL, 0, 1, 1, 2
    .asciiz "(*a"
    .asciiz ""
    CHKHL 0, "444"
    ENDTEST

highlight:
    TEST "highlighting", keysHighlight, F_PASCAL, 7, 4, 4, 5
    .asciiz "BEGIN abcdefghijklmnopq"
    .asciiz "'ab"
    .asciiz "$a %x $ .5 1e5 2.5e-3;"
    .asciiz "x//y"
    .asciiz "(a) a.b"
    CHKHL 0, "22222866666666666666666"
    CHKHL 1, "333"
    CHKHL 2, "1188688811816681111115"
    CHKHL 3, "6444"
    CHKHL 4, "5658656"
    ENDTEST

openLong:
    TEST "open a file with a long line", keysOpenLong, 0, 0, 0, 2, 2
    .repeat 8
        .byte "0123456789"
    .endrep
    .byte 0
    .asciiz "end"
    ENDTEST

; Screen column c shows the line's character c + colOff. The cursor is
; in column 79, after the line's end.
scrollType:
    TEST "scroll while typing", keysScrollType, 0, 80, 0, 0, 1
    .repeat 8
        .byte "0123456789"
    .endrep
    .byte 0
    CHKBYTE EDITFILE::colOff, 1
    CHKSCREEN 0, 0, "1234567890"
    CHKSCREEN 0, 70, "123456789 "
    CHKATTR 0, 78, 1, 0, COLOR_UI
    CHKATTR 0, 79, 1, 1, COLOR_CURSOR
    ENDTEST

scrollCtrlK:
    TEST "scroll with ctrl+k", keysScrollCtrlK, F_SKIPLINES, 80, 0, 2, 0
    CHKBYTE EDITFILE::colOff, 1
    CHKSCREEN 0, 0, "1234567890"
    CHKATTR 0, 0, 79, 0, COLOR_UI
    CHKATTR 0, 79, 1, 1, COLOR_CURSOR
    CHKSCREEN 1, 0, "nd "
    ENDTEST

scrollCtrlJ:
    TEST "scroll back with ctrl+j", keysScrollCtrlJ, F_SKIPLINES, 0, 0, 2, 0
    CHKBYTE EDITFILE::colOff, 0
    CHKSCREEN 0, 0, "0123456789"
    CHKSCREEN 0, 70, "0123456789"
    CHKATTR 0, 0, 1, 1, COLOR_CURSOR
    CHKATTR 0, 1, 79, 0, COLOR_UI
    CHKSCREEN 1, 0, "end"
    ENDTEST

; Line 0's characters on the screen are reversed from column 0 (the
; cursor's, cx 1) to its end in column 78, and line 1's "nd"
scrollSelect:
    TEST "scrolled selection", keysScrollSelect, F_SKIPLINES, 1, 0, 2, 0
    CHKBYTE EDITFILE::inSelection, 1
    CHKBYTE EDITFILE::colOff, 1
    CHKATTR 0, 1, 78, 1, COLOR_UI
    CHKATTR 0, 79, 1, 0, COLOR_UI
    CHKATTR 1, 0, 2, 1, COLOR_UI
    CHKATTR 1, 2, 78, 0, COLOR_UI
    CHKATTR 2, 0, 80, 0, COLOR_UI
    ENDTEST

scroll50:
    TEST "scroll with 50 rows", keysScroll50, F_SKIPLINES, 78, 0, 2, 0
    CHKBYTE EDITFILE::colOff, 1
    CHKSCREEN 0, 0, "1234567890"
    CHKSCREEN 0, 70, "1234567   "
    CHKATTR 0, 77, 1, 1, COLOR_CURSOR
    CHKSCREEN 1, 0, "nd "
    ENDTEST
