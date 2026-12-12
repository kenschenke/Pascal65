;
; doublearray.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"

.export doubleArray

.import doubleArrayHelper

.proc doubleArray
    lda #0              ; The first parameter: a Var array is the
    jsr rtLibLoadParam  ; caller's array's address, as by value
    jmp doubleArrayHelper
.endproc
