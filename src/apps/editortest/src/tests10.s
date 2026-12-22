;
; tests10.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Editor tests at 40 columns (Esc 4): the build line, the file screen and
; the directory screen. Row 23 is the build line, as at 80 columns
; (tests6.s).

.include "editor.inc"
.include "buildresult.inc"
.include "tests.inc"

.export tests

.data

tests:
    .addr summary40, entry40, entryNoLine40, entryCur40, entryOther40
    .addr fs40, fsPages40, dirPages40, dirDown40, dirRight40, dirLeft40
    .addr dirFirst40, dirScratch40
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

; The file screen's box is columns 2 to 37 at 40 columns (pagerows 23)
keysFs40:
    OPENFILE 2
    NEWFILE
    .byte "a", ESC, "4", BACK, "m", 0

; Ten files take two pages
keysFsPages40:
    .byte ESC, "4"
    .repeat 10
        NEWFILE
    .endrep
    .byte BACK, "m", RIGHT, 0

; The directory screen has one pane of 17 rows, columns 3 to 35, with its
; borders at 2 and 36. A script that ends in it leaves its list, which
; editorTestCleanup frees. The disk has 48 SEQ files: title.txt, help.txt,
; the files OPENFILE lists (rows 2 to 7), then m01.txt (row 8) to m40.txt
; (47). Right moves the list and the selection a page, to rows 17 and 34.
keysDirPages40:
    .byte ESC, "4", F1, RIGHT, RIGHT, 0

; Down from the bottom row scrolls the one pane
keysDirDown40:
    .byte ESC, "4"
    OPENFILE 17             ; m10.txt
    .byte 0

; Right from the last page selects the last file, and Left goes back a
; page: rows 17 (top) and 47, then 30
keysDirRight40:
    .byte ESC, "4", F1, RIGHT, RIGHT, RIGHT, LEFT, CR, 0

; Left from the second page goes back to the first, row 6
keysDirLeft40:
    .byte ESC, "4", F1
    .repeat 6
        .byte DOWN
    .endrep
    .byte RIGHT, LEFT, CR, 0

; Left on the first page selects the first file
keysDirFirst40:
    .byte ESC, "4", F1, DOWN, DOWN, LEFT, CR, 0

; The scratch prompt fits in 40 columns with its Y/N. The script ends
; waiting for the answer.
keysDirScratch40:
    .byte ESC, "4", F1, "s", 0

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

; The current file has "*" at column 3 and its number at 5
fs40:
    TEST "file screen at 40", keysFs40, 0, 1, 0, 0, 1
    .asciiz "a"
    CHKBOX 0, 1
    .byte " ", BX_UL, BX_H, BX_H, 0
    CHKBOX 0, 35
    .byte BX_H, BX_H, BX_UR, "  ", 0
    CHKBOX 1, 1
    .byte " ", BX_V, "  Open Files (* = Current File)   ", BX_V, "  ", 0
    CHKBOX 2, 1
    .byte " ", BX_LT, BX_H, 0
    CHKBOX 2, 36
    .byte BX_H, BX_RT, " ", 0
    CHKBOX 4, 2
    .byte BX_V, "  1: hello.txt                    ", BX_V, "  ", 0
    CHKBOX 5, 2
    .byte BX_V, "* 2: No filename (modified)       ", BX_V, 0
    CHKBOX 12, 2
    .byte BX_V, "                                  ", BX_V, 0
    CHKBOX 13, 1
    .byte " ", BX_LT, BX_H, 0
    CHKBOX 13, 36
    .byte BX_H, BX_RT, " ", 0
    CHKBOX 14, 2
    .byte BX_V, "          2 files open            ", BX_V, 0
    CHKBOX 15, 1
    .byte " ", BX_LL, BX_H, 0
    CHKBOX 15, 36
    .byte BX_H, BX_LR, "  ", 0
    CHKSCREEN 17, 3, "Type number to switch to file"
    CHKSCREEN 21, 4, "  Return to Editor"
    ENDTEST

; The second page has the tenth file, as 1
fsPages40:
    TEST "file screen pages at 40", keysFsPages40, 0, 0, 0, 0, 0
    CHKBOX 4, 2
    .byte BX_V, "* 1: No filename                  ", BX_V, 0
    CHKBOX 5, 2
    .byte BX_V, "                                  ", BX_V, 0
    CHKSCREEN 14, 13, "10 files open "
    CHKSCREEN 18, 3, "Showing files 10 - 10     "
    CHKSCREEN 19, 3, "Left / right arrows to see more files"
    ENDTEST

; Rows 34 to 47 on the page, the selection on the first. With one disk the
; status row doesn't name it.
dirPages40:
    TEST "dir pages at 40", keysDirPages40, F_NOFILE, 0, 0, 0, 0
    CHKBOX 0, 1
    .byte " ", BX_UL, BX_H, BX_H, 0
    CHKBOX 0, 34
    .byte BX_H, BX_H, BX_UR, "   ", 0
    CHKSCREEN 1, 11, "m27.txt           seq    "
    CHKBOX 1, 35
    .byte " ", BX_V, "   ", 0
    CHKATTR 1, 3, 33, 1, COLOR_UI
    CHKATTR 2, 3, 33, 0, COLOR_UI
    CHKSCREEN 14, 11, "m40.txt "
    CHKBOX 15, 2
    .byte BX_V, "                                 ", BX_V, "   ", 0
    CHKBOX 17, 2
    .byte BX_V, "                                 ", BX_V, 0
    CHKBOX 18, 1
    .byte " ", BX_LT, BX_H, 0
    CHKBOX 18, 35
    .byte BX_H, BX_RT, " ", 0
    CHKBOX 19, 2
    .byte BX_V, "         48 files found          ", BX_V, 0
    CHKBOX 20, 1
    .byte " ", BX_LL, BX_H, 0
    CHKBOX 20, 35
    .byte BX_H, BX_LR, "   ", 0
    CHKSCREEN 22, 0, "    RETURN:Open R:Rename S:Scratch      "
    CHKSCREEN 23, 0, "    Q:SEQ only *:All                    "
    CHKSCREEN 24, 5, ":Back W:Work disk setup            "
    ENDTEST

dirDown40:
    TEST "dir scroll at 40", keysDirDown40, 0, 0, 0, 1, 1
    .asciiz "x"
    CHKNAME "m10.txt"
    ENDTEST

dirRight40:
    TEST "dir right at 40", keysDirRight40, 0, 0, 0, 1, 1
    .asciiz "x"
    CHKNAME "m23.txt"
    ENDTEST

dirLeft40:
    TEST "dir left at 40", keysDirLeft40, 0, 0, 0, 2, 2
    .asciiz "one"
    .asciiz "two"
    CHKNAME "save.txt"
    ENDTEST

dirFirst40:
    TEST "dir first file at 40", keysDirFirst40, F_SKIPLINES, 0, 0, 20, 0
    CHKNAME "title.txt"
    ENDTEST

dirScratch40:
    TEST "scratch prompt at 40", keysDirScratch40, F_NOFILE, 0, 0, 0, 0
    CHKSCREEN 24, 0, "    Delete title.txt. Sure? Y/N         "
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
