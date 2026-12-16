;
; freeDecl.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; freeDecl routine

.include "ast.inc"
.include "zeropage.inc"
.include "4510macros.inc"

.export freeDecl

.import freeType, freeExpr, freeSymbol, freeSymtab, freeStmt, loadPtr
.import isQZero, rtPushQ, rtPopQ, heapFree, peekQ

.ifdef __DEBUG__
.import isHeapAllocated
.endif

; Pointer to decl in Q
; Carry flag is set if the routine is to follow the "next" chain
.proc freeDecl
    jsr rtPushQ
L1: jsr peekQ
    jsr isQZero
    bne L2
    jsr rtPopQ
    rts

L2:
.ifdef __DEBUG__
    jsr isHeapAllocated
    bne :+
    jsr rtPopQ
    ldz #$11
    brk
    rts
:
.endif

    ; Type. A constant's is shared (getConstType in
    ; src/shared/hdr/consttype.s) and never freed.
    jsr peekQ
    stq ptr1
    .assert DECL_CONST = 0, error, "freeDecl tests DECL_CONST as zero"
    ldz #decl::kind
    nop
    lda (ptr1),z
    beq :+
    ldz #decl::type
    jsr loadPtr
    jsr freeType

    ; Value
:
    jsr peekQ
    stq ptr1
    ldz #decl::value
    jsr loadPtr
    jsr freeExpr

    ; Code
    jsr peekQ
    stq ptr1
    ldz #decl::code
    jsr loadPtr
    sec
    jsr freeStmt

    ; Symtab
    jsr peekQ
    stq ptr1
    ldz #decl::symtab
    jsr loadPtr
    jsr freeSymtab

    ; next
    jsr rtPopQ
    stq ptr1
    ldz #decl::next
    jsr loadPtr
    jsr rtPushQ

    ldq ptr1
    jsr heapFree
    jmp L1
.endproc
