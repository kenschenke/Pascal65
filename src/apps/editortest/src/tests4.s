;
; tests4.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Editor tests: 40 columns (Esc 4), the directory screen, closing files,
; the help file and the editor state (see tests.inc)
;
; The tests open files by their row in the directory screen (see OPENFILE),
; so they don't save any. A test that runs or compiles saves the editor
; state, and the next test's editorRun restores it. Scratching a file moves
; the files after it up a row, so that test comes after the others that
; open files. Then edscreens is scratched, so no later test can show the
; file screen or the directory screen.

.include "editor.inc"
.include "tests.inc"

.export tests

.data

tests:
    .addr cols40, page40, back80, back50, edit40
    .addr closeSecond, closeFirst, dirMove, dirScroll, dirAll, dirSeqOnly
    .addr dirRename, help, helpCopy, run, restoreRun, runScrolled
    .addr restoreScrolled, compile
    .addr restoreCompile, rebuild, restoreRebuild, runSaves, restoreSaved
    .addr screensBuild, screensReload, screensKeep, dirScratch
    .addr screensScratch, screensMissing
    .addr 0

; The key scripts

KEYS

; Esc 4 shows 40 columns by 25 rows. long.txt (OPENFILE 7) is the digits 0
; to 9 twelve times, then "end". Each test's editorRun starts in 80 by 25.
keysCols40:
    OPENFILE 7
    .byte ESC, "4", 0

; A page is 22 lines, as at 80 by 25
keysPage40:
    OPENFILE 3
    .byte ESC, "4", CTRL_N, 0

; Esc 8 and Esc 5 go back to 80 columns, and every row is drawn again
keysBack80:
    OPENFILE 7
    .byte ESC, "4", ESC, "8", 0

keysBack50:
    OPENFILE 7
    .byte ESC, "4", ESC, "5", 0

; Esc 4 closes the edit buffer, and the next key opens it again
keysEdit40:
    NEWFILE
    .byte "ab", ESC, "4", "c", 0

keysCloseSecond:
    OPENFILE 2
    OPENFILE 6
    .byte BACK, "c", 0

keysCloseFirst:
    OPENFILE 2
    OPENFILE 6
    .byte BACK, "m", "1", BACK, "c", 0

; The directory screen has two columns of 17 rows. Right and left move
; between them, and up from the top of the right column goes to the bottom
; of the left one.
keysDirMove:
    .byte F1
    .repeat 17
        .byte DOWN
    .endrep
    .byte RIGHT, LEFT, RIGHT, UP, CR, 0

; Down from the bottom of the right column scrolls, and so does up
keysDirScroll:
    .byte F1
    .repeat 35
        .byte DOWN
    .endrep
    .repeat 18
        .byte UP
    .endrep
    .byte CR, 0

; * shows every file, not just SEQ files. Q shows SEQ files again. The disk's
; files are the program, editor, edscreens, asm.lib, then title.txt.
keysDirAll:
    .byte F1, "*", DOWN, DOWN, DOWN, DOWN, CR, 0

keysDirSeqOnly:
    .byte F1, "*", "q", DOWN, DOWN, CR, 0

; R renames a file. Esc or a blank name doesn't.
keysDirRename:
    .byte F1, DOWN, DOWN, DOWN, "r", "zz", ESC, "r", CR
    .byte "r", "l2.txt", CR, DOWN, DOWN, DOWN, CR, 0

; The help file is read-only
keysHelp:
    .byte HELP, "x", F5, 0

; It can still be copied, but not cut
keysHelpCopy:
    .byte HELP, SELECT, "x", "c"
    NEWFILE
    .byte PASTE, 0

; F5 saves the editor state and returns, to run the program
keysRun:
    OPENFILE 6
    .byte CTRL_K, F5, 0

; The next editorRun opens the files in the state again
keysRestore:
    .byte 0

; The state keeps colOff. long.txt's first line is full, so Ctrl+K
; scrolls (tests2.s), and Left back to column 60 keeps colOff, where the
; cursor alone wouldn't scroll.
keysRunScrolled:
    OPENFILE 7
    .byte CTRL_K
    .repeat 60
        .byte LEFT
    .endrep
    .byte F5, 0

; F7 does the same, to compile. The help file is in the state too.
keysCompile:
    .byte HELP
    OPENFILE 6
    .byte F7, 0

; F8 does the same, to rebuild every unit and compile
keysRebuild:
    OPENFILE 6
    .byte F8, 0

; F5 saves the changed files first
keysRunSaves:
    OPENFILE 6
    .byte "z", F5, 0

; S scratches a file, after asking. Saving save.txt moved it to the end of
; the directory, so prog.pas is still five rows down afterwards.
keysDirScratch:
    .byte F1, DOWN, DOWN, DOWN, DOWN, "s", "n", "s", "y"
    .byte DOWN, DOWN, DOWN, DOWN, CR, 0

; The file screen and the directory screen are in edscreens, which the
; editor loads into its window when it first shows one in an editorRun.
; F7 returns from editorRun, as it does to compile, after loading it.
keysScreensBuild:
    OPENFILE 2
    .byte F7, 0

; The next editorRun loads it again, once for both visits
keysScreensReload:
    .byte BACK, BACK, 0

; A visit to the file screen keeps the buffer, untitled and unsaved
keysScreensKeep:
    NEWFILE
    .byte "abc", BACK, BACK, "d", 0

; S in the directory screen can scratch edscreens itself (the third file
; with *). The screens are still in the window, so the screen goes on.
keysScreensScratch:
    .byte F1, "*", DOWN, DOWN, "s", "y", BACK, 0

; With no edscreens, the next editorRun can't show either screen. The
; status bar says so and the edit screen still works.
keysScreensMissing:
    .byte BACK, F1, HELP, BACK, 0

; The tests

TEXT

; The checks read the screen by the VIC's line step (screenAddr in
; main.s), so a row drawn 80 wide would show in the wrong place
cols40:
    TEST "40 columns", keysCols40, F_SKIPLINES, 0, 0, 2, 0
    CHKCOLS 40
    CHKSCREEN 0, 30, "0123456789"
    CHKSCREEN 1, 0, "end "
    CHKATTR 0, 0, 1, 1, COLOR_CURSOR
    CHKATTR 0, 1, 39, 0, COLOR_UI
    CHKATTR 1, 0, 40, 0, COLOR_UI
    ENDTEST

page40:
    TEST "40 column page", keysPage40, F_SKIPLINES, 0, 22, 200, 0
    CHKWORD EDITFILE::rowOff, 22
    ENDTEST

back80:
    TEST "40 columns, then 80 by 25", keysBack80, F_SKIPLINES, 0, 0, 2, 0
    CHKCOLS 80
    CHKSCREEN 0, 70, "0123456789"
    CHKSCREEN 1, 0, "end "
    CHKATTR 0, 1, 79, 0, COLOR_UI
    ENDTEST

back50:
    TEST "40 columns, then 80 by 50", keysBack50, F_SKIPLINES, 0, 0, 2, 0
    CHKCOLS 80
    CHKSCREEN 0, 70, "0123456789"
    CHKSCREEN 1, 0, "end "
    ENDTEST

edit40:
    TEST "edit across esc 4", keysEdit40, 0, 3, 0, 0, 1
    .asciiz "abc"
    CHKCOLS 40
    CHKSCREEN 0, 0, "abc "
    ENDTEST

closeSecond:
    TEST "close the second file", keysCloseSecond, 0, 0, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKNAME "hello.txt"
    CHKFILES 1
    ENDTEST

closeFirst:
    TEST "close the first file", keysCloseFirst, 0, 0, 0, 2, 2
    .asciiz "one"
    .asciiz "two"
    CHKNAME "save.txt"
    CHKFILES 1
    ENDTEST

dirMove:
    TEST "directory columns", keysDirMove, 0, 0, 0, 1, 1
    .asciiz "x"
    CHKNAME "m09.txt"
    ENDTEST

dirScroll:
    TEST "directory scrolling", keysDirScroll, 0, 0, 0, 1, 1
    .asciiz "x"
    CHKNAME "m10.txt"
    ENDTEST

dirAll:
    TEST "directory, all files", keysDirAll, F_SKIPLINES, 0, 0, 20, 0
    CHKNAME "title.txt"
    ENDTEST

dirSeqOnly:
    TEST "directory, seq files", keysDirSeqOnly, 0, 0, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKNAME "hello.txt"
    ENDTEST

dirRename:
    TEST "directory rename", keysDirRename, F_SKIPLINES, 0, 0, 200, 0
    CHKNAME "l2.txt"
    CHKNOTONDISK "lines200.txt"
    ENDTEST

help:
    TEST "help file", keysHelp, F_SKIPLINES, 0, 0, 42, 0
    CHKNAME "Help File"
    CHKBYTE EDITFILE::readOnly, 1
    CHKBYTE EDITFILE::dirty, 0
    CHKBYTE EDITFILE::device, 8
    CHKLINE 0, "Welcome to Pascal65"
    ENDTEST

helpCopy:
    TEST "copy from the help file", keysHelpCopy, 0, 0, 1, 1, 1
    .asciiz "Welcome to Pascal65"
    CHKFILES 2
    ENDTEST

run:
    TEST "run", keysRun, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_RUN
    CHKFN "save.txt"
    CHKFILES 0
    ENDTEST

restoreRun:
    TEST "restore the state after running", keysRestore, 0, 3, 0, 2, 2
    .asciiz "one"
    .asciiz "two"
    CHKNAME "save.txt"
    CHKFILES 1
    CHKBYTE EDITFILE::device, 8
    CHKBYTE EDITFILE::readOnly, 0
    CHKNOTONDISK "zzstate"
    CHKNOTONDISK "zzprg.prg"
    CHKNOTONDISK "zzprg.ovl"
    ENDTEST

runScrolled:
    TEST "run a scrolled file", keysRunScrolled, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_RUN
    CHKFN "long.txt"
    ENDTEST

restoreScrolled:
    TEST "restore a scrolled file", keysRestore, F_SKIPLINES, 60, 0, 2, 0
    CHKNAME "long.txt"
    CHKBYTE EDITFILE::colOff, 41
    CHKSCREEN 0, 0, "1234567890"
    CHKSCREEN 1, 0, "    "
    ENDTEST

compile:
    TEST "compile", keysCompile, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_COMPILE
    CHKFN "save.txt"
    ENDTEST

restoreCompile:
    TEST "restore two files", keysRestore, 0, 0, 0, 2, 2
    .asciiz "one"
    .asciiz "two"
    CHKNAME "save.txt"
    CHKFILES 2
    ENDTEST

rebuild:
    TEST "rebuild", keysRebuild, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_REBUILD
    CHKFN "save.txt"
    ENDTEST

restoreRebuild:
    TEST "restore after rebuilding", keysRestore, 0, 0, 0, 2, 2
    .asciiz "one"
    .asciiz "two"
    CHKNAME "save.txt"
    CHKFILES 1
    CHKNOTONDISK "zzstate"
    ENDTEST

runSaves:
    TEST "run saves the files", keysRunSaves, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_RUN
    CHKDISK "save.txt"
    .byte "zone", CR, "two", CR, 0
    ENDTEST

restoreSaved:
    TEST "restore a saved file", keysRestore, 0, 1, 0, 2, 2
    .asciiz "zone"
    .asciiz "two"
    CHKNAME "save.txt"
    ENDTEST

screensBuild:
    TEST "screens, then compile", keysScreensBuild, F_NOFILE, 0, 0, 0, 0
    CHKLOOP EDITOR_LOOP_COMPILE
    CHKFN "hello.txt"
    CHKLOADS 1
    ENDTEST

screensReload:
    TEST "screens load again", keysScreensReload, 0, 0, 0, 2, 2
    .asciiz "hello"
    .asciiz "world"
    CHKNAME "hello.txt"
    CHKLOADS 1
    CHKNOTONDISK "zzstate"
    ENDTEST

screensKeep:
    TEST "screens keep the buffer", keysScreensKeep, 0, 4, 0, 0, 1
    .asciiz "abcd"
    CHKFILES 1
    CHKBYTE EDITFILE::dirty, 1
    CHKLOADS 1
    ENDTEST

dirScratch:
    TEST "directory scratch", keysDirScratch, F_SKIPLINES, 0, 0, 8, 0
    CHKNAME "prog.pas"
    CHKNOTONDISK "noeol.txt"
    ENDTEST

screensScratch:
    TEST "scratch edscreens", keysScreensScratch, F_NOFILE, 0, 0, 0, 0
    CHKNOTONDISK "edscreens"
    CHKLOADS 1
    ENDTEST

screensMissing:
    TEST "no edscreens", keysScreensMissing, F_SKIPLINES, 0, 0, 42, 0
    CHKNAME "Help File"
    CHKLOADS 0
    CHKSCREEN 24, 0, "Can't load edscreens"
    ENDTEST
