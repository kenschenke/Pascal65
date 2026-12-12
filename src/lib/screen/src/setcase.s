;
; setcase.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; A charset's lower case half is the 2K after its upper case half. The
; KERNAL's font is the VIC-IV's internal one, CHARPTR $001000, and $001800
; for lower case, so the case is CHARPTR bit 11 ($D069 bit 3), whatever
; font is in use. Writing $D018 (the VIC-II's charset bits) would reset
; CHARPTR, so it is left alone. Cleanup puts the bit back.

.export setLowerCase, setUpperCase, resetCase, restoreCase

CHARPTR = $d068
CASEBIT = $08                   ; CHARPTR bit 11, in $D069

.bss

caseSaved: .res 1               ; Non-zero once savedCase is set
savedCase: .res 1               ; CASEBIT as the program started

.code

.proc setLowerCase
    jsr saveCase
    lda CHARPTR+1
    ora #CASEBIT
    sta CHARPTR+1
    rts
.endproc

.proc setUpperCase
    jsr saveCase
    lda CHARPTR+1
    and #<~CASEBIT
    sta CHARPTR+1
    rts
.endproc

; Saves the case the first time the program sets one
.proc saveCase
    lda caseSaved
    bne :+
    inc caseSaved
    lda CHARPTR+1
    and #CASEBIT
    sta savedCase
:   rts
.endproc

; Called by init: nothing saved yet
.proc resetCase
    lda #0
    sta caseSaved
    rts
.endproc

; Called by cleanup: puts back the case the program started with, if it
; set one
.proc restoreCase
    lda caseSaved
    beq :+
    lda CHARPTR+1
    and #<~CASEBIT
    ora savedCase
    sta CHARPTR+1
:   rts
.endproc
