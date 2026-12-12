;
; getscreensize.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"

.export getScreenSize

.import syncLayout, numCols, numRows

.proc getScreenSize
    jsr syncLayout
    lda #0
    sta sreg
    sta sreg + 1
    tax
    lda numCols
    ldy #0
    jsr rtLibStoreVarParam
    ldx #0
    lda numRows
    ldy #1
    jmp rtLibStoreVarParam
.endproc
