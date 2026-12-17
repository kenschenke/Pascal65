;
; outOper.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; outOper routine

.include "asm.inc"
.include "ast.inc"
.include "icode.inc"
.include "codegen.inc"

.export outOper

.import operand1, genOneInstruction, genTwoInstruction, genThreeAddr
.import heldCount, heldBytes, flushBytes

.bss

; Set if the width and precision are byte literals held back by pshOper
; (heldBytes): the code loads them in place of popping them.
heldWP: .res 1

.code

.proc outOper
    ; Two byte literals held back right before are the width and the
    ; precision, except for TYPE_SCALAR_BYTES and TYPE_HEAP_BYTES, which
    ; have neither.
    lda #0
    sta heldWP
    lda operand1+1
    cmp #TYPE_SCALAR_BYTES
    beq FL
    cmp #TYPE_HEAP_BYTES
    beq FL
    lda heldCount
    cmp #2
    bne FL
    sta heldWP
    lda #0
    sta heldCount
FL: jsr flushBytes

    lda operand1+1
    cmp #TYPE_SCALAR_BYTES
    bne :+
    jsr scalarBytes
    rts

:   cmp #TYPE_HEAP_BYTES
    bne :+
    genThree OC_JSR, RT_WRITEBYTES
    rts

:   cmp #TYPE_REAL
    bne :+
    jsr outReal
    rts

:   cmp #TYPE_STRING_OBJ
    bne :+
    jsr outString
    rts
:   cmp #TYPE_STRING_VAR
    bne :+
    jsr outString
    rts

:   cmp #TYPE_ARRAY
    bne :+
    jsr outArray
    rts

:   jsr popWidth
    lda operand1+1
    cmp #TYPE_STRING_LITERAL
    bne :+
    genThree OC_JSR, RT_WRITESTRLITERAL
    rts
:   genOne OC_TAX
    genTwoAbsolute OC_LDA_IMMEDIATE, operand1+1
    genThree OC_JSR, RT_WRITEVALUE
    rts
.endproc

.proc outArray
    jsr popWidth
    genTwoImmediate OC_STA_ZEROPAGE, ZP_TMP1
    genThree OC_JSR, RT_POPEAX
    genOne OC_PHA
    genOne OC_TXA
    genOne OC_PHA
    genTwoImmediate OC_LDA_ZEROPAGE, ZP_TMP1
    genThree OC_JSR, RT_PUSHAX
    genOne OC_PLA
    genOne OC_TAX
    genOne OC_PLA
    genThree OC_JSR, RT_WRITECHARARRAY
    rts
.endproc

.proc outReal
    lda heldWP
    beq :+
    genTwoAbsolute OC_LDA_IMMEDIATE, heldBytes+1    ; precision
    bra :++
:   genThree OC_JSR, RT_POPEAX                  ; precision
:   genTwoImmediate OC_STA_ZEROPAGE, ZP_TMP1    ; store precision in tmp1
    jsr popWidth2
    genOne OC_PHA                               ; store width on CPU stack
    genThree OC_JSR, RT_POPTOREAL               ; put value in FPACC
    genTwoImmediate OC_LDA_ZEROPAGE, ZP_TMP1    ; load precision from tmp1
    genThree OC_JSR, RT_FPOUT                   ; output value to string
    genOne OC_TAX                               ; put value width in X
    genOne OC_PLA                               ; pop field width off CPU stack
    genTwoImmediate OC_BEQ, 3                   ; skip if field width is zero
    genThree OC_JSR, RT_LEFTPAD                 ; right pad value inside field width
    genTwoImmediate OC_LDA_IMMEDIATE, ZP_FPBUF  ; load pointer to string in A/X
    genTwoImmediate OC_LDX_IMMEDIATE, 0
    genThree OC_JSR, RT_PRINTZ                  ; output string of floating point
    rts
.endproc

.proc outString
    jsr popWidth
    genOne OC_TAX                               ; transfer width to X
    genTwoAbsolute OC_LDA_IMMEDIATE, operand1+1
    genThree OC_JSR, RT_WRITEVALUE
    rts
.endproc

.proc scalarBytes
    genThree OC_JSR, RT_POPEAX
    genOne OC_PHA
    genOne OC_TXA
    genOne OC_PHA
    genThree OC_JSR, RT_POPTOINTOP1AND2
    genTwoImmediate OC_LDA_IMMEDIATE, ZP_INTOP1L
    genTwoImmediate OC_LDX_IMMEDIATE, 0
    genThree OC_JSR, RT_PUSHEAX
    genOne OC_PLA
    genOne OC_TAX
    genOne OC_PLA
    genThree OC_JSR, RT_PUSHEAX
    genThree OC_JSR, RT_WRITEBYTES
    rts
.endproc

; This routine writes the code that leaves the width in A, past the
; precision, which is ignored (popWidth), or popped already (popWidth2):
; two pops, or a load of the width held back (heldWP).
.proc popWidth
    lda heldWP
    bne popWidth2
    genThree OC_JSR, RT_POPEAX                  ; precision - ignore
    ; Fall through to popWidth2
.endproc

.proc popWidth2
    lda heldWP
    beq :+
    genTwoAbsolute OC_LDA_IMMEDIATE, heldBytes  ; width
    rts
:   genThree OC_JSR, RT_POPEAX                  ; width
    rts
.endproc
