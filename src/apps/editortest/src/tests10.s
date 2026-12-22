;
; tests10.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Editor tests at 40 columns (Esc 4): the build line. Row 23 is the build
; line, as at 80 columns (tests6.s).

.include "editor.inc"
.include "buildresult.inc"
.include "tests.inc"

.export tests

.data

tests:
    .addr summary40, entry40, entryNoLine40, entryCur40, entryOther40
    .addr saveAs40          ; Last, since it writes zz.txt
    .addr 0

; The key scripts

KEYS

keysType40:
    NEWFILE
    .byte "a", ESC, "4", 0

keysOpen40:
    OPENFILE 2              ; hello.txt
    .byte ESC, "4", 0

; F3 names a new file without clearing the screen, and the build line then
; leaves the name out
keysSaveAs40:
    NEWFILE
    .byte "a", ESC, "4", F3, "zz.txt", CR, 0

; The tests

TEXT

; The summary is cut at the end of the line
summary40:
    TEST "build summary at 40", keysType40, 0, 1, 0, 0, 1, build40
    .asciiz "a"
    CHKSCREEN 23, 0, "Build Failed: Errors: 40, Warnings: 6553"
    ENDTEST

; At 40 columns an entry is "E 12: msg, file" (W for a warning), cut a
; space before "Msg x of y", which ends in the last column
entry40:
    TEST "build entry at 40", keysType40, 0, 1, 0, 0, 1, buildEntry40
    .asciiz "a"
    CHKSCREEN 23, 0, "W 65535: Incompatible assignm Msg 2 of 2"
    ENDTEST

; Line 0 is "E: ", and the file is shown when the current file has no name
entryNoLine40:
    TEST "entry with no line at 40", keysType40, 0, 1, 0, 0, 1, buildNoLine40
    .asciiz "a"
    CHKSCREEN 23, 0, "E: an error, abcdefghijkl.pas Msg 1 of 2"
    ENDTEST

; The current file's name is left out, another file's isn't
entryCur40:
    TEST "current file at 40", keysOpen40, 0, 0, 0, 2, 2, buildCur40
    .asciiz "hello"
    .asciiz "world"
    CHKSCREEN 23, 0, "E 3: an error                 Msg 1 of 2"
    ENDTEST

entryOther40:
    TEST "other file at 40", keysOpen40, 0, 0, 0, 2, 2, buildOther40
    .asciiz "hello"
    .asciiz "world"
    CHKSCREEN 23, 0, "W 12: an error, x.pas         Msg 2 of 2"
    ENDTEST

saveAs40:
    TEST "save as at 40", keysSaveAs40, 0, 1, 0, 0, 1, buildSaveAs40
    .asciiz "a"
    CHKSCREEN 23, 0, "E 3: an error                 Msg 1 of 1"
    ENDTEST

; The build results

build40:
    BUILD BUILD_FAILED, 40, 65535, BUILD_SUMMARY
    BFILE "prog.pas"
    BENTRY BUILD_ERROR, 0, 1, msgError
    ENDBUILD

buildEntry40:
    BUILD BUILD_FAILED, 1, 1, 1
    BFILE "abcdefghijkl.pas"
    BENTRY BUILD_ERROR, 0, 1, msgError
    BENTRY BUILD_WARNING, 0, 65535, msgIncompat
    ENDBUILD

buildNoLine40:
    BUILD BUILD_FAILED, 1, 1, 0
    BFILE "abcdefghijkl.pas"
    BENTRY BUILD_ERROR, 0, 0, msgError
    BENTRY BUILD_WARNING, 0, 65535, msgIncompat
    ENDBUILD

buildCur40:
    BUILD BUILD_FAILED, 1, 1, 0
    BFILE "hello.txt"
    BFILE "x.pas"
    BENTRY BUILD_ERROR, 0, 3, msgError
    BENTRY BUILD_WARNING, 1, 12, msgError
    ENDBUILD

buildOther40:
    BUILD BUILD_FAILED, 1, 1, 1
    BFILE "hello.txt"
    BFILE "x.pas"
    BENTRY BUILD_ERROR, 0, 3, msgError
    BENTRY BUILD_WARNING, 1, 12, msgError
    ENDBUILD

buildSaveAs40:
    BUILD BUILD_FAILED, 1, 0, 0
    BFILE "zz.txt"
    BENTRY BUILD_ERROR, 0, 3, msgError
    ENDBUILD

msgError: .asciiz "an error"
msgIncompat: .asciiz "Incompatible assignment"
