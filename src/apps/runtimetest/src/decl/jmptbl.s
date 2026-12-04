;
; jmptbl.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The jump table entries the code under test calls, at RT_BASE
; (runtimetest.cfg). strconvert.s calls heapAlloc through it. Any other
; entry fails the suite.

.include "asm.inc"
; Not rtt.inc: it defines the chain magic, as asm.inc does

.import heapAlloc, rttFail

.assert RT_BASE = $2028, error, "runtimetest.cfg puts JMPTBL at $2028"

.segment "JMPTBL"

.repeat (RT_HEAPALLOC - RT_BASE) / 3
    jmp noEntry
.endrep
    jmp heapAlloc           ; RT_HEAPALLOC

.data

strNoEntry: .asciiz "jump table entry the suite has no routine for"

.code

.proc noEntry
    lda #<strNoEntry
    ldx #>strNoEntry
    jmp rttFail
.endproc
