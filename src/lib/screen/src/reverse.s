;
; reverse.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"

.export setReverse, reverse

.bss

reverse: .res 1                 ; $80 when reversed, cleared by init

.code

.proc setReverse
    lda #0
    jsr rtLibLoadParam
    beq :+
    lda #$80
:   sta reverse
    rts
.endproc
