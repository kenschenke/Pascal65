;
; keybuf.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Keyboard input

.include "editor.inc"
.include "zeropage.inc"
.include "4510macros.inc"
.include "asmlib.inc"

.export clearKeyBuf, editorReadKey, editorWaitKey

.import renderCursor

.ifdef __EDITORTEST__
.import editorTestNextKey, editorTestPeekKey
.export fixAlphaCase        ; For the test's getline (editortest.s)
.endif

KEYBUF = $d610
VICCTRL1 = $d011            ; Bit 7 is bit 8 of the raster line

; Frames between the cursor's blinks: about three a second
BLINK_FRAMES = 20

.bss

blinkCount: .res 1          ; Frames left until the next blink
cursorShown: .res 1         ; 1 if the cursor is drawn
lastRaster: .res 1          ; VICCTRL1 bit 7 when last looked at

.code

; Waits for a key in the edit screen and reads it (editorReadKey). While it
; waits, the cursor blinks: renderCursor erases and draws it again every
; BLINK_FRAMES frames. A frame is counted when the raster passes line 256,
; once a frame. The cursor is drawn again when the key comes, so the
; callers find it drawn, as editorRefreshScreen left it.
;
; It doesn't blink with no file open, which has no cursor, or in a
; selection: erasing the cursor there would take the reverse off a selected
; character.
;
; In the test build the script's CH_TEST_BLINK stands for BLINK_FRAMES
; frames passing. The end of the script leaves the cursor as the blinks
; left it, for the test's checks.
.proc editorWaitKey
    ldq currentFile
    jsr isQZero
    beq RD                  ; No file, no cursor
    ldz #EDITFILE::inSelection
    nop
    lda (currentFile),z
    bne RD                  ; No blink in a selection
    lda #1
    sta cursorShown
.ifndef __EDITORTEST__
    lda VICCTRL1
    and #$80
    sta lastRaster
.endif
NB: lda #BLINK_FRAMES
    sta blinkCount
L1:
.ifdef __EDITORTEST__
    jsr editorTestPeekKey   ; The script's next key, not taken
    beq RD                  ; The script ends: leave the cursor as it is
    cmp #CH_TEST_BLINK
    bne KY
    jsr editorTestNextKey   ; Take it
.else
    lda KEYBUF
    bne KY
    lda VICCTRL1
    and #$80
    tax
    eor lastRaster
    stx lastRaster
    beq L1                  ; No change
    txa
    beq L1                  ; Back to the top of the frame
    dec blinkCount
    bne L1
.endif
    lda cursorShown         ; Blink
    eor #1
    sta cursorShown
    lsr                     ; C set to draw it, clear to erase it
    jsr renderCursor
    bra NB

KY: lda cursorShown
    bne RD
    sec                     ; Draw it again
    jsr renderCursor
RD:
.ifdef __EDITORTEST__
    jsr editorTestPeekKey   ; Frames pass with no blink: drop them
    cmp #CH_TEST_BLINK
    bne :+
    jsr editorTestNextKey
    bra RD
:
.endif
    jmp editorReadKey
.endproc

.proc clearKeyBuf
    lda #0
L1: ldx KEYBUF
    beq L2
    sta KEYBUF
    bne L1
L2: rts
.endproc

.proc fixAlphaCase
    cmp #96
    bcc L1
    cmp #123
    bcs L2
    sec
    sbc #32
    jmp L2
L1: cmp #64
    bcc L2
    cmp #91
    bcs L2
    clc
    adc #128
L2: rts
.endproc

.proc editorReadKey
    lda #0                  ; Use tmp1 as an "Escape-pressed" flag
    sta tmp1
L1:
.ifdef __EDITORTEST__
    jsr editorTestNextKey   ; The test's key script (editortest.s)
.else
    ldx KEYBUF
    beq L1
    lda #0
    sta KEYBUF
.endif
    txa
    ; brk
    ldx tmp1                ; Was the last key esc?
    beq NE                  ; Branch if not
    cmp #'4'
    bne :+
    lda #CH_40_COLS
    rts
:   cmp #'5'
    bne :+
    lda #CH_50_ROWS
    rts
:   cmp #'8'
    bne :+
    lda #CH_25_ROWS
    rts
:   jsr fixAlphaCase
    cmp #'j'
    bne :+
    lda #CTRL_J
    rts
:   cmp #'b'
    bne :+
    lda #CTRL_B
    rts
:   cmp #'e'
    bne :+
    lda #CTRL_E
    rts
:   cmp #'k'
    bne :+
    lda #CTRL_K
    rts
:   cmp #CH_CURS_UP
    bne :+
    lda #CTRL_P
    rts
:   cmp #CH_CURS_DOWN
    bne :+
    lda #CTRL_N
    rts
:   cmp #'p'
    bne :+
    lda #CH_DELETE_SOL
    rts
:   cmp #'q'
    bne :+
    lda #CH_DELETE_EOL
    rts
:   cmp #'v'
    bne :+
    lda #CTRL_V
    rts
:   cmp #'w'
    bne :+
    lda #CTRL_W
    rts
    ; Not an Esc command, so it's the key as it would be without the Esc.
    ; fixAlphaCase has already converted it.
:   cmp #$af            ; "^" (up arrow)
    bne :+
    lda #$5e
:   rts

NE: cmp #CH_ESC
    bne :+
    lda #1
    sta tmp1
    lbra L1
:   cmp #CH_ESC_FIRST   ; Only an Esc command makes these codes
    bcc :+
    cmp #CH_ESC_LAST+1
    lbcc L1             ; Drop it
:   cmp #$40            ; "@"
    bne :+
    rts
:   cmp #$af            ; "^" (up arrow)
    bne :+
    lda #$5e
    rts
:   jsr fixAlphaCase
    rts
.endproc

