;
; doublerecord.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "runtime.inc"

.import doubleRecordHelper

.export doubleRecord

.proc doubleRecord
    lda #0              ; The first parameter: a Var record is the
    jsr rtLibLoadParam  ; caller's record's address, as by value
    jmp doubleRecordHelper
.endproc
