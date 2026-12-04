;
; stubs.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; array.s, linked whole, imports routines for real numbers, input, output
; and type conversion that the declaration block routines never call.
; These stand in for them, so the suite doesn't link their files and
; everything those import. Calling one fails the suite.

.include "rtt.inc"

.export convertType, skipSpaces, FPINP, COMPLM, writeByte

.import rttFail

.data

strStub: .asciiz "called a stub"

.code

convertType:
skipSpaces:
FPINP:
COMPLM:
writeByte:
    LDAX strStub
    jmp rttFail
