;
; tests11.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Editor tests of keeping the screen mode: the editor starts in the mode
; its EDITORCTX gives (F_MODE* in tests.inc) and writes each change back
; to it (CHK_MODE), and the state file (zzstate, editorstate.s) carries
; the mode across a run. A test that writes zzstate comes right before
; the test that reads it, which deletes it.

.include "editor.inc"
.include "buildresult.inc"
.include "tests.inc"

.export tests

.data

tests:
    .addr start40, start50, startBad
    .addr esc4From80, esc5From80, esc8From40, esc5From40
    .addr esc4From50, esc8From50
    .addr save40, restore40, saveNoFile40, restoreNoFile40
    .addr save50, restore50, noState80
    .addr oldState, oldStateRead
    .addr 0

; The key scripts

KEYS

keysNone:
    .byte 0

keysEsc4:
    .byte ESC, "4", 0

keysEsc5:
    .byte ESC, "5", 0

keysEsc8:
    .byte ESC, "8", 0

; F7 with hello.txt open at 40 columns writes zzstate, then compiles
keysSave40:
    OPENFILE 2              ; hello.txt
    .byte ESC, "4", F7, 0

; F4 (the theme screen) saves the state with no file open
keysTheme:
    .byte F4, 0

; F5 with hello.txt open, the cursor on its second line
keysSave50:
    OPENFILE 2
    .byte DOWN, RIGHT, F5, 0

; A zzstate of another version: a text file the editor saves
keysOldState:
    NEWFILE
    .byte "x", F3, "zzstate", CR, 0

; The tests

TEXT

; Started in each mode the context can give
start40:
    TEST "start at 40", keysNone, F_NOFILE|F_MODE40, 0, 0, 0, 0
    CHKCOLS 40
    CHKROWS 22
    CHKMODE SCREENMODE_40X25
    CHKSCREEN 24, 0, "F1:open F3:save F5:run F7:build "
    ENDTEST

start50:
    TEST "start at 50 rows", keysNone, F_NOFILE|F_MODE50, 0, 0, 0, 0
    CHKCOLS 80
    CHKROWS 47
    CHKMODE SCREENMODE_80X50
    CHKSCREEN 49, 0, "F1:open F3:save F5:run F7:compile"
    ENDTEST

; A mode that doesn't exist is 80 by 25, and the context gets that
startBad:
    TEST "start in an unknown mode", keysNone, F_NOFILE|F_MODEBAD, 0, 0, 0, 0
    CHKCOLS 80
    CHKROWS 22
    CHKMODE SCREENMODE_80X25
    CHKSCREEN 24, 0, "F1:open F3:save F5:run F7:compile"
    ENDTEST

; Each Esc leaves its mode in the context, from each of the other modes
esc4From80:
    TEST "esc 4 from 80 by 25", keysEsc4, F_NOFILE, 0, 0, 0, 0
    CHKCOLS 40
    CHKMODE SCREENMODE_40X25
    ENDTEST

esc5From80:
    TEST "esc 5 from 80 by 25", keysEsc5, F_NOFILE, 0, 0, 0, 0
    CHKROWS 47
    CHKMODE SCREENMODE_80X50
    ENDTEST

esc8From40:
    TEST "esc 8 from 40", keysEsc8, F_NOFILE|F_MODE40, 0, 0, 0, 0
    CHKCOLS 80
    CHKROWS 22
    CHKMODE SCREENMODE_80X25
    ENDTEST

esc5From40:
    TEST "esc 5 from 40", keysEsc5, F_NOFILE|F_MODE40, 0, 0, 0, 0
    CHKCOLS 80
    CHKROWS 47
    CHKMODE SCREENMODE_80X50
    ENDTEST

esc4From50:
    TEST "esc 4 from 50 rows", keysEsc4, F_NOFILE|F_MODE50, 0, 0, 0, 0
    CHKCOLS 40
    CHKROWS 22
    CHKMODE SCREENMODE_40X25
    ENDTEST

esc8From50:
    TEST "esc 8 from 50 rows", keysEsc8, F_NOFILE|F_MODE50, 0, 0, 0, 0
    CHKCOLS 80
    CHKROWS 22
    CHKMODE SCREENMODE_80X25
    ENDTEST

; The state file starts with the version and the mode
save40:
    TEST "save the state at 40", keysSave40, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_COMPILE
    CHKMODE SCREENMODE_40X25
    CHKDISKBIN "zzstate", 21
    .byte STATE_VERSION, SCREENMODE_40X25, 1
    .byte 1, 9, "hello.txt", 8  ; current, the name's length, name, device
    .byte 0, 0, 0, 0, 0, 0      ; cx, cy, colOff, rowOff
    ENDTEST

; The context says 80 by 25, as after a run (the app's BSS is new), and
; the state file says 40
restore40:
    TEST "restore at 40", keysNone, 0, 0, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKNAME "hello.txt"
    CHKCOLS 40
    CHKMODE SCREENMODE_40X25
    CHKSCREEN 22, 0, "hello.txt         "
    CHKSCREEN 22, 26, "C:1   R:1"
    CHKSCREEN 24, 0, "F1:open F3:save F5:run F7:build "
    CHKNOTONDISK "zzstate"
    ENDTEST

; With no file open the state is saved for the mode alone
saveNoFile40:
    TEST "save the mode alone", keysTheme, F_NOFILE|F_MODE40, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_THEME
    CHKDISKBIN "zzstate", 3
    .byte STATE_VERSION, SCREENMODE_40X25, 0
    ENDTEST

restoreNoFile40:
    TEST "restore the mode alone", keysNone, F_NOFILE, 0, 0, 0, 0
    CHKCOLS 40
    CHKMODE SCREENMODE_40X25
    CHKSCREEN 24, 0, "F1:open F3:save F5:run F7:build "
    CHKNOTONDISK "zzstate"
    ENDTEST

save50:
    TEST "save the state at 50 rows", keysSave50, F_NOFILE|F_MODE50, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_RUN
    CHKDISKBIN "zzstate", 21
    .byte STATE_VERSION, SCREENMODE_80X50, 1
    .byte 1, 9, "hello.txt", 8
    .byte 1, 1, 0, 0, 0, 0
    ENDTEST

restore50:
    TEST "restore at 50 rows", keysNone, 0, 1, 1, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKROWS 47
    CHKMODE SCREENMODE_80X50
    CHKSCREEN 49, 0, "F1:open F3:save F5:run F7:compile"
    CHKNOTONDISK "zzstate"
    ENDTEST

; At 80 by 25 with no file open there is nothing to save
noState80:
    TEST "no state to save", keysTheme, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_THEME
    CHKNOTONDISK "zzstate"
    ENDTEST

oldState:
    TEST "a zzstate of another version", keysOldState, 0, 1, 0, 0, 1
    .asciiz "x"
    CHKDISK "zzstate"
    .byte "x", CR, 0
    ENDTEST

; It opens nothing and is deleted, and the context's mode stays
oldStateRead:
    TEST "read another version", keysNone, F_NOFILE|F_MODE40, 0, 0, 0, 0
    CHKCOLS 40
    CHKMODE SCREENMODE_40X25
    CHKNOTONDISK "zzstate"
    ENDTEST
