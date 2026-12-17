;
; processIcodeInstructions.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; processIcodeInstructions routine

.include "asm.inc"
.include "c64.inc"
.include "icode.inc"
.include "codegen.inc"
.include "cbm_kernal.inc"

.export processIcodeInstructions, readIcodeByte, pendingPops, pendingAsf
.export readStatus, pendingComp, pendingTypes, writeComp
.export pendingCall, callLevel, writeCall, flushCall

.import readInstruction, instruction
.import genThreeAddr, genOneInstruction, genTwoInstruction, genBinary, genTrinary, genUnary
.import holdPush, flushPush, pendingAddr, heldCount, flushAddr, flushBytes
.import isBytePush

.bss

readStatus: .res 1
; POPs not written yet. A POF that follows them pops them too (popFrameN).
pendingPops: .res 1
; The level of an ASF not written yet, plus one, or 0. The JSR after it
; activates the stack frame (callRoutine).
pendingAsf: .res 1
; A comparison not written yet (genComp): its comparison byte, with
; RT_COMP_AND or RT_COMP_OR if an And or Or merged into it, or 0. BIF and
; BIT merge it into compBranchFalse and compBranchTrue, and And and Or
; into its flags (andOr); any other instruction writes it first
; (flushComp).
pendingComp: .res 1
pendingTypes: .res 2        ; its two types
; A call not written yet (jsrOper): $80, plus 1 for a library routine and
; 2 for a routine at level 2, or 0. POF writes it with popFrameN's byte
; after the address (pofOper); any other instruction but LOC and POP
; writes it first (flushCall).
pendingCall: .res 1
callLevel: .res 1           ; its routine's level

.data

; The call routines (writeCall), by pendingCall's low bits plus 4 for the
; form with popFrameN's byte. A library routine not at level 2 has none.
callRoutinesLo:
    .byte <RT_CALLROUTINE, <RT_CALLLIBROUTINE
    .byte <RT_CALLROUTINE2, <RT_CALLLIBROUTINE2
    .byte <RT_CALLROUTINEN, 0
    .byte <RT_CALLROUTINE2N, <RT_CALLLIBROUTINE2N
callRoutinesHi:
    .byte >RT_CALLROUTINE, >RT_CALLLIBROUTINE
    .byte >RT_CALLROUTINE2, >RT_CALLLIBROUTINE2
    .byte >RT_CALLROUTINEN, 0
    .byte >RT_CALLROUTINE2N, >RT_CALLLIBROUTINE2N

.code

.proc processIcodeInstructions
    lda #0
    sta pendingPops
    sta pendingAsf
    sta pendingComp
    sta pendingCall
    sta pendingAddr
    sta heldCount
    lda #1
    sta holdPush
L1: jsr readIcodeByte
    ; ldx #2
    ; jsr CHKIN
    ; jsr CHRIN
    sta instruction
    ; jsr READST
    ; lda STATUS
    lda readStatus
    and #$40
    beq :+
    jsr flushCall
    jsr flushComp
    jsr flushAddr
    jsr flushBytes
    jsr flushPops
    jsr flushPush
    lda #0
    sta holdPush
    rts

:   lda instruction
    jsr readInstruction
    jsr flushHeld
    lda instruction
    cmp #IC_POP
    bne :+
    inc pendingPops
    jmp L1
:   cmp #IC_POF
    beq :+
    jsr flushPops
    lda instruction
:

    bit #IC_MASK_TRINARY
    beq :+
    jsr genTrinary
    bra L1

:   bit #IC_MASK_BINARY
    beq :+
    jsr genBinary
    bra L1

:   bit #IC_MASK_UNARY
    beq :+
    jsr genUnary
    bra L1

:   cmp #IC_ONL
    bne :+
    jsr newline
    bra L1

:   cmp #IC_AND
    bne :+
    jsr andOr
    bra L1
:   cmp #IC_ORA
    bne :+
    jsr andOr
    jmp L1

:   cmp #IC_ROU
    bne :+
    jsr roundTrunc
    jmp L1
:   cmp #IC_TRU
    bne :+
    jsr roundTrunc
    jmp L1

:   cmp #IC_DEL
    bne :+
    genThree OC_JSR, RT_POPANDFREE
    jmp L1

    ; The end of a unit's init block (UIC in genUnary)
:   cmp #IC_UIR
    bne :+
    lda #OC_RTS
    jsr genOneInstruction
    jmp L1

:   cmp #IC_DEF
    bne :+
    genThree OC_JSR, RT_FILEFREE
    jmp L1

:   cmp #IC_CNL
    bne :+
    genThree OC_JSR, RT_CLEARINPUTBUF
    jmp L1

:   cmp #IC_NOT
    bne :+
    jsr notOper
    jmp L1

:   cmp #IC_SSR
    bne :+
    jsr ssrOper
    jmp L1

:   cmp #IC_SSW
    bne :+
    jsr sswOper
    jmp L1

:   cmp #IC_FSO
    bne :+
    genThree OC_JSR, RT_GETSTRBUFFER
    genThree OC_JSR, RT_PUSHEAX
    jmp L1

:   cmp #IC_JRP
    bne :+
    jsr jrpOper
    jmp L1

:   cmp #IC_RTS
    bne :+
    genThree OC_JMP, RT_RETURNFROMROUTINE

:   jmp L1
.endproc

.proc readIcodeByte
    phx
    ldx #2
    jsr CHKIN
    jsr CHRIN
    plx
    pha
    lda STATUS
    sta readStatus
    pla
    rts
.endproc

; An And or Or right after a comparison merges into it: compInline (or
; compBranchFalse or compBranchTrue) does the And or Or. A comparison
; that already has one is written first.
.proc andOr
    ldx pendingComp
    beq L0
    pha
    txa
    and #RT_COMP_AND | RT_COMP_OR
    bne FL
    pla
    ldx #RT_COMP_AND
    cmp #IC_AND
    beq :+
    ldx #RT_COMP_OR
:   txa
    ora pendingComp
    sta pendingComp
    rts
FL: jsr flushComp
    pla

L0: pha

    genThree OC_JSR, RT_POPTOINTOP1
    genThree OC_JSR, RT_POPTOINTOP2
    genTwoImmediate OC_LDA_ZEROPAGE, ZP_INTOP1L

    pla
    cmp #IC_AND
    bne :+
    lda #OC_AND_ZEROPAGE
    bra L1
:   lda #OC_ORA_ZEROPAGE

L1: ldx #ZP_INTOP2L
    jsr genTwoInstruction

    genThree OC_JSR, RT_PUSHBYTESTACK

    rts
.endproc

.proc newline
    genTwoImmediate OC_LDA_IMMEDIATE, 13     ; carriage return
    genThree OC_JSR, CHROUT

    rts
.endproc

.proc roundTrunc
    pha

    genThree OC_JSR, RT_POPTOREAL

    pla
    cmp #IC_ROU
    bne :+
    genTwoImmediate OC_LDA_IMMEDIATE, 0
    genThree OC_JSR, RT_PRECRD

:   genThree OC_JSR, RT_FLOATTOINT16
    genThree OC_JSR, RT_PUSHFROMINTOP1

    rts
.endproc

.proc notOper
    genThree OC_JSR, RT_POPEAX
    genTwoImmediate OC_AND_IMMEDIATE, 1
    genTwoImmediate OC_EOR_IMMEDIATE, 1
    genThree OC_JSR, RT_PUSHEAX

    rts
.endproc

.proc ssrOper
    genThree OC_JSR, RT_POPEAX
    genThree OC_JSR, RT_STRINGSUBSCRIPTREAD
    genTwoImmediate OC_LDX_IMMEDIATE, 0
    genTwoImmediate OC_STX_ZEROPAGE, ZP_SREGL
    genTwoImmediate OC_STX_ZEROPAGE, ZP_SREGH
    genThree OC_JSR, RT_PUSHEAX

    rts
.endproc

.proc sswOper
    genThree OC_JSR, RT_POPEAX
    genTwoImmediate OC_STA_ZEROPAGE, ZP_TMP1
    genThree OC_JSR, RT_POPEAX
    genTwoImmediate OC_LDY_ZEROPAGE, ZP_TMP1
    genThree OC_JSR, RT_STRINGSUBSCRIPTCALC
    genThree OC_JSR, RT_PUSHADDRSTACK

    rts
.endproc

.proc jrpOper
    ; Activate the stack frame
    genOne OC_PLA
    genTwoImmediate OC_STA_ZEROPAGE, ZP_STACKFRAMEH
    genOne OC_PLA
    genTwoImmediate OC_STA_ZEROPAGE, ZP_STACKFRAMEL
    genThree OC_JSR, RT_POPEAX
    genTwoImmediate OC_STA_ZEROPAGE, ZP_TMP1
    genTwoImmediate OC_STX_ZEROPAGE, ZP_TMP2
    genTwoImmediate OC_LDA_ZEROPAGE, ZP_NESTINGLEVEL
    genOne OC_PHA
    genTwoImmediate OC_LDA_ZEROPAGE, ZP_SREGL
    genTwoImmediate OC_STA_ZEROPAGE, ZP_NESTINGLEVEL
    genThree OC_JMP_INDIRECT, ZP_TMP1

    rts
.endproc

; This routine writes a comparison not written yet (pendingComp), with the
; runtime routine in X/Y: compInline from flushComp, or compBranchFalse or
; compBranchTrue, which bifOper and bitOper follow with the target.
.proc writeComp
    lda #OC_JSR
    jsr genThreeAddr
    lda pendingTypes
    jsr genOneInstruction
    lda pendingTypes+1
    jsr genOneInstruction
    lda pendingComp
    pha
    lda #0
    sta pendingComp
    pla
    jmp genOneInstruction
.endproc

; This routine writes what is held back from the instructions before the
; one just read (instruction), unless it takes it: a pushEax (genThreeAddr)
; unless its code starts with popEax, a comparison unless it is BIF, BIT,
; And or Or, a variable's address (pshOper) unless it is SET, and byte
; literals (pshOper) unless it is OUT or pushes another, and a call
; (jsrOper) unless it is POP, POF or LOC (only PPF names the label, and
; a call through a pointer isn't held) with no POPs before it.
.proc flushHeld
    lda instruction
    cmp #IC_POP
    beq KC
    cmp #IC_POF
    beq KC
    cmp #IC_LOC
    bne :+
    lda pendingPops
    beq KC
:   jsr flushCall
KC: lda instruction
    cmp #IC_CCT
    beq :+
    cmp #IC_NEG
    beq :+
    cmp #IC_NOT
    beq :+
    jsr flushPush
:   lda instruction
    cmp #IC_BIF
    beq :+
    cmp #IC_BIT
    beq :+
    cmp #IC_AND
    beq :+
    cmp #IC_ORA
    beq :+
    jsr flushComp
:   lda instruction
    cmp #IC_SET
    beq :+
    jsr flushAddr
:   lda instruction
    cmp #IC_OUT
    beq DN
    cmp #IC_PSH
    bne FB
    jsr isBytePush
    beq DN
FB: jmp flushBytes
DN: rts
.endproc

; This routine writes the call held back (pendingCall): the routine's
; level, unless it is at level 2, and its address (0, relocated by the
; linker) follow the JSR. A is 0 for the form without popFrameN's byte,
; or 4 for the one with it, which the caller writes (pofOper).
.proc writeCall
    ora pendingCall
    and #7
    tax
    lda callRoutinesHi,x
    tay
    lda callRoutinesLo,x
    tax
    lda #OC_JSR
    jsr genThreeAddr
    lda pendingCall
    and #2
    bne AD
    lda callLevel
    jsr genOneInstruction
AD: lda #0
    sta pendingCall
    jsr genOneInstruction
    lda #0
    jmp genOneInstruction
.endproc

; This routine writes the call held back, if there is one, without
; popFrameN's byte: a POF after it writes popFrameN (pofOper).
.proc flushCall
    lda pendingCall
    beq :+
    lda #0
    jmp writeCall
:   rts
.endproc

.proc flushComp
    lda pendingComp
    beq :+
    ldx #<RT_COMPINLINE
    ldy #>RT_COMPINLINE
    jmp writeComp
:   rts
.endproc

; This routine writes the POPs not written yet.
.proc flushPops
L1: lda pendingPops
    beq DN
    genThree OC_JSR, RT_INCSP4
    dec pendingPops
    bra L1
DN: rts
.endproc
