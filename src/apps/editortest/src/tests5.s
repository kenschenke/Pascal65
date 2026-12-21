;
; tests5.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Editor tests: selecting, cutting, copying and pasting, the longest line
; and keys with no file open, and the build result editorRun is given (see
; tests.inc)

.include "editor.inc"
.include "buildresult.inc"
.include "tests.inc"

.export tests

.data

tests:
    .addr scroll40, end40
    .addr cutLast, cutFirst, cutAll, pasteTop, pasteMiddle, pasteEnd
    .addr selectUp, selectBs, selectCancel, pastePascal, typeLong
    .addr joinLong, atCaret, escKeys, noFileQuit
    .addr noFileHelp, helpWithFile, ignoredKeys, ignoredClean, escOther
    .addr buildNone, buildKept, titleScreen, noFileTheme
    .addr 0

; The key scripts

KEYS

; At 40 columns (Esc 4) the text scrolls sideways at column 40: colOff
; steps from 0 to 17, then 34, 51, 68 and 81, the most it can be (121 -
; 40). long.txt (OPENFILE 7) is the digits 0 to 9 twelve times. tests6.s
; switches the mode with the text scrolled.
keysScroll40:
    OPENFILE 7
    .byte ESC, "4"
    .repeat 40
        .byte RIGHT
    .endrep
    .byte 0

; Ctrl+K goes to column 120, after the line's last character
keysEnd40:
    OPENFILE 7
    .byte ESC, "4", CTRL_K, 0

; Ctrl+Y starts a selection at the cursor's line and the cursor keys move
; its other end. X cuts the selected lines.
keysCutLast:
    NEWFILE
    .byte "a", CR, "b", CR, "c", UP, SELECT, DOWN, "x", 0

keysCutFirst:
    NEWFILE
    .byte "a", CR, "b", UP, SELECT, "x", 0

keysCutAll:
    NEWFILE
    .byte "a", CR, "b", SELECT, UP, "x", 0

; Ctrl+U pastes the lines above the cursor's line
keysPasteTop:
    NEWFILE
    .byte "a", CR, "b", SELECT, "c", CTRL_B, PASTE, 0

keysPasteMiddle:
    NEWFILE
    .byte "a", CR, "b", UP, SELECT, DOWN, "c", PASTE, 0

; Pasting on the line after a file's last line (see tests2.s)
keysPasteEnd:
    OPENFILE 2
    .byte SELECT, "c", CTRL_E, PASTE, 0

; The cursor above the selection's start
keysSelectUp:
    NEWFILE
    .byte "a", CR, "b", CR, "c", SELECT, UP, UP, "c", CTRL_E, PASTE, 0

; Backspace deletes the selected lines
keysSelectBs:
    NEWFILE
    .byte "a", CR, "b", SELECT, BS, 0

; Back cancels a selection. Other keys do nothing while there is one.
keysSelectCancel:
    NEWFILE
    .byte "a", SELECT, "z", BACK, "b", 0

; Pasting into a Pascal file highlights the pasted lines. They are inside
; the comment the line after them is in.
keysPastePascal:
    NEWFILE
    .byte "(* a", CR, "b *) c", UP, SELECT, DOWN, "c", CTRL_E, PASTE, 0

; A line holds at most 120 characters: typing, Ins and Tab add none to
; a full line
keysTypeLong:
    NEWFILE
    .repeat 125
        .byte "a"
    .endrep
    .byte HOME, INS, CTRL_K, TABKEY, "b", 0

; Backspace doesn't join lines that would be too long together (60 and
; 70), and joins them once they make a full line (60 and 60)
keysJoinLong:
    NEWFILE
    .repeat 60
        .byte "a"
    .endrep
    .byte CR
    .repeat 70
        .byte "b"
    .endrep
    .byte HOME, BS, CTRL_K
    .repeat 10
        .byte BS
    .endrep
    .byte HOME, BS, 0

; @ and the up arrow ($af) aren't changed like letters
keysAtCaret:
    NEWFILE
    .byte "@", $af, 0

; Esc B, Esc E and Esc V are Ctrl+B, Ctrl+E and Ctrl+V
keysEscKeys:
    NEWFILE
    .byte "a", CR, "b", ESC, "b", "x", ESC, "e", "y", ESC, "v", 0

; With every file closed, Ctrl+X quits. The keys after it aren't read.
keysNoFileQuit:
    NEWFILE
    .byte BACK, "c", CTRL_X, BACK, "n", 0

; Help with a file open
keysHelpWithFile:
    NEWFILE
    .byte "a", HELP, 0

; Keys the editor doesn't use aren't typed: F2, Ctrl+A, F3 with Shift
; ($86) and F14 ($fe)
keysIgnoredKeys:
    NEWFILE
    .byte "a", CH_F2, $01, $86, $fe, "b", 0

; and don't make the file modified
keysIgnoredClean:
    OPENFILE 2
    .byte CH_F2, $01, 0

; Esc and a key that isn't an Esc command types the key
keysEscOther:
    NEWFILE
    .byte ESC, "x", ESC, "X", 0

; The title screen shows while no file is open. Typing does nothing.
; Typing with a build result. The editor doesn't use it yet; it must only
; keep the pointer, and not change the result.
keysBuild:
    NEWFILE
    .byte "hi", 0

keysTitleScreen:
    .byte "x", BACK, "n", 0

; F4 with no file open. It saves the state, so it comes last.
keysNoFileTheme:
    NEWFILE
    .byte BACK, "c", F4, 0

keysNoFileHelp:
    NEWFILE
    .byte BACK, "c", HELP, 0

; The tests

TEXT

; Screen column c shows the line's character c + colOff. The cursor is in
; column 23 (40 - 17).
scroll40:
    TEST "scroll at 40 columns", keysScroll40, F_SKIPLINES, 40, 0, 2, 0
    CHKCOLS 40
    CHKBYTE EDITFILE::colOff, 17
    CHKSCREEN 0, 0, "7890123456"
    CHKATTR 0, 23, 1, 1, COLOR_CURSOR
    ENDTEST

; Characters 81 to 119 are in columns 0 to 38, and the cursor in 39
end40:
    TEST "end of a line at 40", keysEnd40, F_SKIPLINES, 120, 0, 2, 0
    CHKBYTE EDITFILE::colOff, 81
    CHKSCREEN 0, 0, "1234567890"
    CHKSCREEN 0, 30, "123456789 "
    CHKATTR 0, 39, 1, 1, COLOR_CURSOR
    CHKSCREEN 1, 0, "    "
    ENDTEST

cutLast:
    TEST "cut the last lines", keysCutLast, 0, 1, 0, 0, 1
    .asciiz "a"
    CHKBYTE EDITFILE::inSelection, 0
    ENDTEST

cutFirst:
    TEST "cut the first line", keysCutFirst, 0, 1, 0, 0, 1
    .asciiz "b"
    ENDTEST

cutAll:
    TEST "cut every line", keysCutAll, 0, 0, 0, 0, 0
    ENDTEST

pasteTop:
    TEST "paste on the first line", keysPasteTop, 0, 0, 1, 2, 3
    .asciiz "b"
    .asciiz "a"
    .asciiz "b"
    ENDTEST

pasteMiddle:
    TEST "paste two lines", keysPasteMiddle, 0, 1, 3, 3, 4
    .asciiz "a"
    .asciiz "a"
    .asciiz "b"
    .asciiz "b"
    ENDTEST

pasteEnd:
    TEST "paste after the last line", keysPasteEnd, 0, 0, 3, 3, 3
    .asciiz "hello"
    .asciiz "world"
    .asciiz "hello"
    ENDTEST

selectUp:
    TEST "select upwards", keysSelectUp, 0, 0, 5, 5, 6
    .asciiz "a"
    .asciiz "b"
    .asciiz "a"
    .asciiz "b"
    .asciiz "c"
    .asciiz "c"
    ENDTEST

selectBs:
    TEST "backspace a selection", keysSelectBs, 0, 1, 0, 0, 1
    .asciiz "a"
    ENDTEST

selectCancel:
    TEST "cancel a selection", keysSelectCancel, 0, 2, 0, 0, 1
    .asciiz "ab"
    CHKBYTE EDITFILE::inSelection, 0
    ENDTEST

pastePascal:
    TEST "paste into pascal", keysPastePascal, F_PASCAL, 0, 3, 3, 4
    .asciiz "(* a"
    .asciiz "(* a"
    .asciiz "b *) c"
    .asciiz "b *) c"
    CHKHL 0, "4444"
    CHKHL 1, "4444"
    CHKHL 2, "444486"
    CHKHL 3, "444486"
    ENDTEST

; The cursor after the line is off the screen, so it scrolls (tests2.s).
; The status bar's column has three digits, and R: after it is whole.
typeLong:
    TEST "type a long line", keysTypeLong, 0, 120, 0, 0, 1
    .repeat 120
        .byte "a"
    .endrep
    .byte 0
    CHKBYTE EDITFILE::colOff, 41
    CHKSCREEN 22, STATUSCOL_X_LABEL, "C:121  R:1   "
    ENDTEST

joinLong:
    TEST "join long lines", keysJoinLong, 0, 60, 0, 0, 1
    .repeat 60
        .byte "a"
    .endrep
    .repeat 60
        .byte "b"
    .endrep
    .byte 0
    ENDTEST

atCaret:
    TEST "at sign and up arrow", keysAtCaret, 0, 2, 0, 0, 1
    .asciiz "@^"
    ENDTEST

escKeys:
    TEST "esc b, e and v", keysEscKeys, 0, 1, 1, 1, 2
    .asciiz "xa"
    .asciiz "yb"
    ENDTEST

noFileQuit:
    TEST "quit with no file open", keysNoFileQuit, F_NOFILE, 0, 0, 0, 0
    CHKFILES 0
    ENDTEST

noFileHelp:
    TEST "help with no file open", keysNoFileHelp, F_SKIPLINES, 0, 0, 36, 0
    CHKNAME "Help File"
    CHKFILES 1
    ENDTEST

helpWithFile:
    TEST "help with a file open", keysHelpWithFile, F_SKIPLINES, 0, 0, 36, 0
    CHKNAME "Help File"
    CHKFILES 2
    ENDTEST

ignoredKeys:
    TEST "ignored keys", keysIgnoredKeys, 0, 2, 0, 0, 1
    .asciiz "ab"
    ENDTEST

ignoredClean:
    TEST "ignored keys, not modified", keysIgnoredClean, 0, 0, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKBYTE EDITFILE::dirty, 0
    ENDTEST

escOther:
    TEST "esc and another key", keysEscOther, 0, 2, 0, 0, 1
    .asciiz "xX"
    ENDTEST

; With no build result the test gives editorRun an empty one
buildNone:
    TEST "no build result", keysBuild, 0, 2, 0, 0, 1
    .asciiz "hi"
    CHKBUILD BUILDRESULT::state, BUILD_NONE
    CHKBUILD BUILDRESULT::numEntries, 0
    CHKBUILD BUILDRESULT::current, BUILD_SUMMARY
    ENDTEST

; Two files and three entries, more errors than are kept
buildKept:
    TEST "build result", keysBuild, 0, 2, 0, 0, 1, buildFailed
    .asciiz "hi"
    CHKBUILD BUILDRESULT::state, BUILD_FAILED
    CHKBUILD BUILDRESULT::numErrors, 40
    CHKBUILD BUILDRESULT::numErrors+1, 0
    CHKBUILD BUILDRESULT::numWarns, 1
    CHKBUILD BUILDRESULT::numEntries, 3
    CHKBUILD BUILDRESULT::numFiles, 2
    CHKBUILD BUILDRESULT::current, 1
    CHKBUILD BUILDRESULT::files+BUILD_FILENAME_SIZE+4, '2'
    CHKBUILD BUILDRESULT::files+BUILD_FILENAME_SIZE+9, 0
    CHKBUILD BUILDRESULT::entries+BUILDENTRY::line, 16
    CHKBUILD BUILDRESULT::entries+BUILDENTRY::msg, <msgError
    CHKBUILD BUILDRESULT::entries+BUILDENTRY::msg+1, >msgError
    CHKBUILD BUILDRESULT::entries+BUILDENTRY::msg+2, 0
    CHKBUILD BUILDRESULT::entries+8+BUILDENTRY::kind, BUILD_WARNING
    CHKBUILD BUILDRESULT::entries+8+BUILDENTRY::fileIdx, 1
    CHKBUILD BUILDRESULT::entries+8+BUILDENTRY::line+1, 1
    CHKBUILD BUILDRESULT::entries+16+BUILDENTRY::kind, BUILD_ERROR
    CHKBUILD BUILDRESULT::entries+16+BUILDENTRY::line, 0
    CHKBUILD BUILDRESULT::entries+16+BUILDENTRY::msg+1, >msgWarning
    CHKBUILD BUILDRESULT::entries+24+BUILDENTRY::msg, 0
    ENDTEST

buildFailed:
    BUILD BUILD_FAILED, 40, 1, 1
    BFILE "file1.pas"
    BENTRY BUILD_ERROR, 0, 16, msgError
    BFILE "unit2.pas"
    BENTRY BUILD_WARNING, 1, 300, msgWarning
    BENTRY BUILD_ERROR, 1, 0, msgWarning
    ENDBUILD

msgError: .asciiz "an error"
msgWarning: .asciiz "a warning"

titleScreen:
    TEST "typing on the title screen", keysTitleScreen, 0, 0, 0, 0, 0
    CHKFILES 1
    ENDTEST

noFileTheme:
    TEST "theme with no file open", keysNoFileTheme, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_THEME
    ENDTEST
