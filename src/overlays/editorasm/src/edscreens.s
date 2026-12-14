;
; edscreens.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Loads the screens file, edscreens, into the screens window.
;
; The file screen and the directory screen (filescreen.s, dirscreen.s and
; diskdir.s) are linked at the window, EDITOR_SCRWIN, near the top of the
; overlay space, into a second file the link writes (cfg-mega65.cfg). The
; editor stays loaded: its state, the open files and the clipboard are
; never saved to show a screen. The screens' BSS is in the editor's, so it
; lasts between visits.
;
; The editor calls into the window only through showFileScreenStub and
; showDirScreenStub, which load it first if it isn't loaded.
;
; The rule: nothing may load into the window while code in the window is
; running, since the load would replace the code it returns to. The
; screens call each other and editor routines, none of which load; the
; editor reaches them only through the stubs. A later file sharing the
; window must keep to this: it and the screens never call each other.

.include "cbm_kernal.inc"
.include "asmlib.inc"
.include "editoroverlay.inc"

.export showFileScreenStub, showDirScreenStub, initScreensWindow
.export screensLoads

.import showFileScreen, showDirScreen, editorSetStatusMsg
.import __SCRWIN__

; The coverage build (src/apps/editortest) puts the window where its
; probes leave room
.ifndef COVMAP
.assert __SCRWIN__ = EDITOR_SCRWIN, error, "the window isn't EDITOR_SCRWIN"
.endif

.bss

; Non-zero once the window holds the screens. The BSS holds garbage each
; time the editor is loaded, and the compiler's overlays overwrite the
; window while the editor is away, so editorRun clears it.
screensLoaded: .res 1
; The number of times the screens were loaded since editorRun was entered,
; for the editor tests (editorTestState)
screensLoads: .res 1

.data

fname: .byte "edscreens"
fnameEnd:
loadFailMsg: .asciiz "Can't load edscreens"

.code

; editorRun calls this on entry: the window must be loaded again
.proc initScreensWindow
    lda #0
    sta screensLoaded
    sta screensLoads
    rts
.endproc

; Loads the screens into the window if they aren't there. The carry is
; clear if they are. If the load fails, the status bar says so and the
; carry is set. The window may then hold part of the file, so the next
; call loads it again.
.proc loadScreens
    lda screensLoaded
    bne OK
    lda #fnameEnd - fname
    ldx #<fname
    ldy #>fname
    jsr SETNAM
    lda #1
    ldx sysDevice           ; edscreens is a system file
    ldy #1                  ; The file's own load address
    jsr SETLFS
    lda #0
    jsr LOAD
    bcs ER
    inc screensLoaded
    inc screensLoads
OK: clc
    rts

ER: lda #<loadFailMsg
    ldx #>loadFailMsg
    jsr editorSetStatusMsg
    sec
    rts
.endproc

.proc showFileScreenStub
    jsr loadScreens
    bcs :+
    jmp showFileScreen
:   rts
.endproc

.proc showDirScreenStub
    jsr loadScreens
    bcs :+
    jmp showDirScreen
:   rts
.endproc
