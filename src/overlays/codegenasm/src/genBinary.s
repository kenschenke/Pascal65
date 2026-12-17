;
; genBinary.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; genBinary routine

.include "asm.inc"
.include "ast.inc"
.include "icode.inc"
.include "asmlib.inc"
.include "linker.inc"
.include "codegen.inc"

.export genBinary

.import genOneInstruction, genTwoInstruction, genThreeAddr
.import operand1, operand2, strbuf
.import pendingPops, pendingComp, pendingTypes, pendingAddr, writeHeldOffset
.import pendingCall, writeCall, flushCall

.bss

declRoutine: .res 2         ; the runtime routine declOper calls

.code

.proc genBinary

    cmp #IC_MOD
    bne :+
    genTwoAbsolute OC_LDA_IMMEDIATE, operand1+1
    genTwoAbsolute OC_LDX_IMMEDIATE, operand2+1
    genThree OC_JSR, RT_MOD
    rts

:   cmp #IC_DIV
    bne :+
    genTwoAbsolute OC_LDA_IMMEDIATE, operand1+1
    genTwoAbsolute OC_LDX_IMMEDIATE, operand2+1
    genThree OC_JSR, RT_DIVIDE
    rts

:   cmp #IC_SET
    bne :+
    jsr setOper
    rts

:   cmp #IC_CCT
    bne :+
    jsr cctOper
    rts

:   cmp #IC_EQU
    bne :+
    lda #EXPR_EQ
    jsr genComp
    rts
:   cmp #IC_NEQ
    bne :+
    lda #EXPR_NE
    jsr genComp
    rts
:   cmp #IC_LST
    bne :+
    lda #EXPR_LT
    jsr genComp
    rts
:   cmp #IC_LSE
    bne :+
    lda #EXPR_LTE
    jsr genComp
    rts
:   cmp #IC_GRT
    bne :+
    lda #EXPR_GT
    jsr genComp
    rts
:   cmp #IC_GTE
    bne :+
    lda #EXPR_GTE
    jsr genComp
    rts

:   cmp #IC_POF
    bne :+
    jsr pofOper
    rts

:   cmp #IC_PUF
    bne :+
    jsr pufOper
    rts

:   cmp #IC_SFH
    bne :+
    jsr sfhOper
    rts

:   cmp #IC_CVI
    bne :+
    jsr cviOper
    rts

:   cmp #IC_DCF
    bne :+
    jsr dcfOper
    rts

:   cmp #IC_DCC
    bne :+
    jsr dccOper
    rts

:   cmp #IC_DCA
    bne :+
    jsr dcaOper

:   rts
.endproc

.proc cviOper
    ; The two types follow the JSR
    genThree OC_JSR, RT_CONVERTINLINE
    lda operand1+1
    jsr genOneInstruction
    lda operand2+1
    jmp genOneInstruction
.endproc

.proc dccOper
    lda #<RT_CLONEDECL
    ldx #>RT_CLONEDECL
    bra declOper
.endproc

.proc dcfOper
    lda #<RT_FREEDECL
    ldx #>RT_FREEDECL
    bra declOper
.endproc

.proc dcaOper
    lda #<RT_ASSIGNDECL
    ldx #>RT_ASSIGNDECL
    ; Fall through to declOper
.endproc

; This routine writes DCC, DCF and DCA: the declaration block's address
; (the label in strbuf) in A/X, the kind (operand 2) in Y, and a JSR to the
; runtime routine in A/X.
.proc declOper
    sta declRoutine
    stx declRoutine+1
    lda #<strbuf
    ldx #>strbuf
    ldy #LINKADDR_LOW
    ldz #1
    jsr linkAddressLookup

    genTwoImmediate OC_LDA_IMMEDIATE, 0

    lda #<strbuf
    ldx #>strbuf
    ldy #LINKADDR_HIGH
    ldz #1
    jsr linkAddressLookup

    genTwoImmediate OC_LDX_IMMEDIATE, 0
    genTwoAbsolute OC_LDY_IMMEDIATE, operand2+1
    lda #OC_JSR
    ldx declRoutine
    ldy declRoutine+1
    jmp genThreeAddr
.endproc

.proc genComp
    pha

    lda operand1+1
    cmp #TYPE_ENUMERATION
    beq enum1
    cmp #TYPE_ENUMERATION_VALUE
    bne L1

enum1:
    lda #TYPE_WORD
    sta operand1+1

L1: lda operand2+1
    cmp #TYPE_ENUMERATION
    beq enum2
    cmp #TYPE_ENUMERATION_VALUE
    bne L2

enum2:
    lda #TYPE_WORD
    sta operand2+1

L2: ; Held back, to merge with a branch, And or Or after it. The two
    ; types and the comparison follow the JSR (writeComp).
    lda operand1+1
    sta pendingTypes
    lda operand2+1
    sta pendingTypes+1
    pla
    sta pendingComp
    rts
.endproc

.proc cctOper
    genThree OC_JSR, RT_POPEAX
    genTwoImmediate OC_STA_ZEROPAGE, ZP_PTR2L
    genTwoImmediate OC_STX_ZEROPAGE, ZP_PTR2H
    genThree OC_JSR, RT_POPEAX
    genTwoImmediate OC_STA_ZEROPAGE, ZP_PTR1L
    genTwoImmediate OC_STX_ZEROPAGE, ZP_PTR1H
    genTwoAbsolute OC_LDA_IMMEDIATE, operand1+1
    genTwoAbsolute OC_LDX_IMMEDIATE, operand2+1
    genThree OC_JSR, RT_CONCATSTRING
    genThree OC_JSR, RT_PUSHEAX
    rts
.endproc

.proc pufOper
    ; callRoutine stores the return address
    lda operand1+1
    cmp #2
    bne :+
    genThree OC_JSR, RT_PUSHFRAMECALL2
    rts
:   genTwoAbsolute OC_LDY_IMMEDIATE, operand1+1
    ; This leaves the stack frame pointer on the CPU stack. It is
    ; popped back off by callRoutine.
    genThree OC_JSR, RT_PUSHFRAMECALL
    rts
.endproc

; Pops the parameters (the POPs before this) and removes the stack frame,
; leaving a function's value. popFrameN takes the number of parameters,
; plus $80 for a function, from the byte after the JSR. A call held
; right before (pendingCall) takes the byte after its address instead,
; plus RT_CALL_POPS, and the routine's return pops them (callRoutine2N
; and the like), unless there are too many parameters for the byte or
; the routine is a library's not at level 2.
.proc pofOper
    lda pendingCall
    beq OL
    lda pendingPops
    cmp #RT_CALL_POPS
    bcs FL
    lda pendingCall
    and #3
    cmp #1                  ; a library routine not at level 2
    beq FL
    lda #4
    jsr writeCall
    lda #RT_CALL_POPS
    bra CT
FL: jsr flushCall
OL: genThree OC_JSR, RT_POPFRAMEN
    lda #0
CT: ldx operand1+1
    beq :+
    ora #$80
:   ora pendingPops
    jsr genOneInstruction
    lda #0
    sta pendingPops
    rts
.endproc

.proc sfhOper
    ; ReadStr: the string object is on the stack. setStringInput
    ; copies it to the input buffer and sets the input file handle.
    lda operand1+1
    cmp #FH_STRING
    bne :+
    lda operand2+1
    beq :+                  ; Branch if output (WriteStr)
    genThree OC_JSR, RT_POPEAX
    genThree OC_JSR, RT_SETSTRINGINPUT
    rts

:   lda operand1+1
    cmp #FH_FILENUM
    bne :+
    genThree OC_JSR, RT_POPEAX
    genTwoImmediate OC_LDA_ZEROPAGE, ZP_SREGL
    bra L1
:   genTwoAbsolute OC_LDA_IMMEDIATE, operand1+1

L1: genTwoAbsolute OC_LDX_IMMEDIATE, operand2+1
    genThree OC_JSR, RT_SETFH

    lda operand1+1
    cmp #FH_STRING
    bne :+
    genThree OC_JSR, RT_RESETSTRBUFFER
:   rts
.endproc

; A variable's address held back right before (pendingAddr, at level 1 or
; 2) merges into the assignment: assignGlobal or assignVar2 with the
; offset and the two types, or assignStrGlobal or assignStrVar2 with the
; offset and the value's type.
.proc setOper
    lda pendingAddr
    beq NA
    lda operand1+1
    cmp #TYPE_STRING_VAR
    beq SV
    lda pendingAddr
    cmp #1
    bne :+
    genThree OC_JSR, RT_ASSIGNGLOBAL
    bra :++
:   genThree OC_JSR, RT_ASSIGNVAR2
:   jsr writeHeldOffset
    lda operand1+1
    jsr genOneInstruction
    lda operand2+1
    jmp genOneInstruction
SV: lda pendingAddr
    cmp #1
    bne :+
    genThree OC_JSR, RT_ASSIGNSTRGLOBAL
    bra :++
:   genThree OC_JSR, RT_ASSIGNSTRVAR2
:   jsr writeHeldOffset
    lda operand2+1
    jmp genOneInstruction

NA: lda operand1+1
    cmp #TYPE_STRING_VAR
    beq :+

    ; The variable's type and the value's follow the JSR
    genThree OC_JSR, RT_ASSIGNINLINE
    lda operand1+1
    jsr genOneInstruction
    lda operand2+1
    jmp genOneInstruction

    ; The value's type follows the JSR
:   genThree OC_JSR, RT_ASSIGNSTRINLINE
    lda operand2+1
    jmp genOneInstruction
    rts
.endproc
