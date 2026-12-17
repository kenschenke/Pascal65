;
; checkconst.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; checkConstTypes checks that every constant has its kind's shared type
; (getConstType in src/shared/hdr/consttype.s), once the test's source and
; the units it uses are parsed or loaded: by the parser, from a TPU or from
; a header. It walks the module's declarations and each unit's, and the
; declarations in their routines. Tests 16 and 17 must have at least the
; constants minConsts gives, so the walk is seen to reach them: test 16's
; own, and test 17's from test 16's TPU and an old sound.hdr.

.include "ast.inc"
.include "asmlib.inc"
.include "zeropage.inc"
.include "4510macros.inc"

.export checkConstTypes

.import testFail, printLine, unitList, astRoot, getConstType

.data

strNotShared: .byte 13, "A constant's type isn't shared", 13, 0
strTooFew: .byte 13, "Too few constants were checked: ", 0

; Pairs of a test and the fewest constants it must have, ending with 0
minConsts:
    .byte 16, 23            ; 22 in its interface, 1 in its implementation
    .byte 17, 48            ; test 16's interface and Sound's 26
    .byte 0

.bss

testNum: .res 1
count: .res 2
cur: .res 4
intBuf: .res 7

.code

; This routine checks the constants of the test numbered in A
.proc checkConstTypes
    sta testNum
    lda #0
    sta count
    sta count+1

    ldq astRoot
    jsr checkDecls

    ldq unitList
L1: jsr isQZero
    beq L2
    stq cur
    jsr pushQ
    ldq cur
    stq ptr1
    ldz #unit::astRoot
    neg
    neg
    nop
    lda (ptr1),z
    jsr checkDecls
    jsr popQ
    stq ptr1
    ldz #unit::next
    neg
    neg
    nop
    lda (ptr1),z
    bra L1

    ; Does the test have a minimum?
L2: ldx #0
:   lda minConsts,x
    beq DN
    cmp testNum
    beq :+
    inx
    inx
    bra :-
:   lda count+1
    bne DN
    lda count
    cmp minConsts+1,x
    bcs DN
    lda #<strTooFew
    ldx #>strTooFew
    jsr printLine
    lda count
    sta intOp1
    lda count+1
    sta intOp1+1
    lda #<intBuf
    ldx #>intBuf
    jsr writeInt16
    lda #<intBuf
    ldx #>intBuf
    jsr printLine
    jmp testFail

DN: rts
.endproc

; This routine checks the chain of declarations starting with the one in
; Q, and the declarations in each one's block
.proc checkDecls
L1: jsr isQZero
    bne :+
    rts
:   stq cur
    jsr pushQ
    ldq cur
    stq ptr1
    .assert DECL_CONST = 0, error, "checkDecls tests DECL_CONST as zero"
    ldz #decl::kind
    nop
    lda (ptr1),z
    bne L2
    jsr checkConst

    ; The declarations in its block
L2: jsr peekCur
    ldz #decl::code
    neg
    neg
    nop
    lda (ptr1),z
    jsr isQZero
    beq L3
    jsr checkStmt

    ; The next declaration
L3: jsr popQ
    stq ptr1
    ldz #decl::next
    neg
    neg
    nop
    lda (ptr1),z
    bra L1
.endproc

; This routine checks the declarations of the block statement in Q: its
; own, and a unit's interface's.
.proc checkStmt
    stq cur
    jsr pushQ
    ldq cur
    stq ptr1
    ldz #stmt::decl
    neg
    neg
    nop
    lda (ptr1),z
    jsr checkDecls
    jsr popQ
    stq ptr1
    ldz #stmt::interfaceDecl
    neg
    neg
    nop
    lda (ptr1),z
    jmp checkDecls
.endproc

; This routine checks the constant in ptr1: its type must be the one
; getConstType gives its kind.
.proc checkConst
    inc count
    bne :+
    inc count+1
:   ldz #decl::type
    neg
    neg
    nop
    lda (ptr1),z
    stq cur
    jsr isQZero
    beq Bad
    stq ptr2
    ldz #type::kind
    nop
    lda (ptr2),z
    jsr getConstType        ; in ptr4
    bcc Bad
    ldx #3
:   lda ptr4,x
    cmp cur,x
    bne Bad
    dex
    bpl :-
    rts

Bad:
    lda #<strNotShared
    ldx #>strNotShared
    jsr printLine
    jmp testFail
.endproc

; This routine loads ptr1 with the declaration on top of the runtime stack
.proc peekCur
    ldz #0
    neg
    neg
    nop
    lda (stackPointer),z
    stq ptr1
    rts
.endproc
