;
; genTrinary.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; genTrinary routine

.include "asm.inc"
.include "icode.inc"
.include "asmlib.inc"
.include "linker.inc"
.include "codegen.inc"

.export genTrinary

.import pshOper, outOper, inpOper, strbuf, dataInstruction
.import genOneInstruction, genTwoInstruction, genThreeAddr, operand1
.import genArrayInit, genRecordInit, operand2, operand3
.import pendingAsf, ovlTags, ovlNumTag, genOvlBytes, strOvlThunk
.import pendingCall, callLevel

.proc genTrinary
    cmp #IC_ADD
    bne :+
    ldx #.lobyte(RT_ADDINLINE)
    ldy #.hibyte(RT_ADDINLINE)
    jsr genMathInline
    rts

:   cmp #IC_SUB
    bne :+
    ldx #.lobyte(RT_SUBINLINE)
    ldy #.hibyte(RT_SUBINLINE)
    jsr genMathInline
    rts

:   cmp #IC_MUL
    bne :+
    ldx #.lobyte(RT_MULTIPLY)
    ldy #.hibyte(RT_MULTIPLY)
    jsr genMath
    rts

:   cmp #IC_DVI
    bne :+
    ldx #.lobyte(RT_DIVINT)
    ldy #.hibyte(RT_DIVINT)
    jsr genMath
    rts

:   cmp #IC_BWA
    bne :+
    ldx #.lobyte(RT_BITWISEAND)
    ldy #.hibyte(RT_BITWISEAND)
    jsr genMath
    rts

:   cmp #IC_BWO
    bne :+
    ldx #.lobyte(RT_BITWISEOR)
    ldy #.hibyte(RT_BITWISEOR)
    jsr genMath
    rts

:   cmp #IC_BWX
    bne :+
    ldx #.lobyte(RT_BITWISEXOR)
    ldy #.hibyte(RT_BITWISEXOR)
    jsr genMath
    rts

:   cmp #IC_BSL
    bne :+
    ldx #.lobyte(RT_BITWISELSHIFT)
    ldy #.hibyte(RT_BITWISELSHIFT)
    jsr genMath
    rts

:   cmp #IC_BSR
    bne :+
    ldx #.lobyte(RT_BITWISERSHIFT)
    ldy #.hibyte(RT_BITWISERSHIFT)
    jsr genMath
    rts

:   cmp #IC_JSR
    bne :+
    jsr jsrOper
    rts

:   cmp #IC_PRP
    bne :+
    jsr prpOper
    rts

:   cmp #IC_DAT
    bne :+
    jsr dataInstruction

:   rts
.endproc

; Writes a JSR to the routine in X/Y followed by the three types.
.proc genMathInline
    lda #OC_JSR
    jsr genThreeAddr
    lda operand1+1
    jsr genOneInstruction
    lda operand2+1
    jsr genOneInstruction
    lda operand3+1
    jmp genOneInstruction
.endproc

.proc genMath
    phx
    phy

    genTwoAbsolute OC_LDA_IMMEDIATE, operand1+1
    genTwoAbsolute OC_LDX_IMMEDIATE, operand2+1
    genTwoAbsolute OC_LDY_IMMEDIATE, operand3+1
    ply
    plx
    lda #OC_JSR
    jsr genThreeAddr
    rts
.endproc

.proc jsrOper
    lda pendingAsf
    beq NA
    lda operand3+1
    cmp #ICODE_CALL_OVERLAY
    bne :+
    jmp ovlCall
    ; ASF and the call in one: callRoutine (or callLibRoutine) takes the
    ; level, unless the routine is at level 2, and the routine's address
    ; from the bytes after the JSR. The call is held (pendingCall) until
    ; the POF, which writes it with the count byte (pofOper), or another
    ; instruction, which writes it as it is (flushCall). Nothing is written
    ; while it is held, so the address's relocation is made now, where
    ; both forms put it.
:   lda pendingAsf
    dec a                   ; the level
    sta callLevel
    ldx operand3+1          ; 1 for a library routine
    ldz #4                  ; past the JSR and the level
    cmp #2
    bne :+
    inx                     ; level 2
    inx
    ldz #3                  ; past the JSR
:   txa
    ora #$80
    sta pendingCall
    lda #0
    sta pendingAsf
    lda #<strbuf
    ldx #>strbuf
    ldy #LINKADDR_BOTH
    jmp linkAddressLookup

NA:
    lda #<strbuf
    ldx #>strbuf
    ldy #LINKADDR_BOTH
    ldz #1
    jsr linkAddressLookup
    lda operand3+1
    beq :+
    genThree OC_JSR, 0
    rts

:   genThree OC_JMP, 0
    rts
.endproc

; A call into an overlay unit from outside the unit (ICODE_CALL_OVERLAY).
; The overlay manager loads the unit's overlay, then does what
; callRoutine does (plans/overlays.md). Its inline bytes are the level,
; unless the routine is at level 2, the overlay's number and the
; routine's address:
;    JSR RT_CALLOVLROUTINE2, overlay, address
;    JSR RT_CALLOVLROUTINE, level, overlay, address
.proc ovlCall
    lda pendingAsf
    cmp #3                  ; level 2, plus one
    bne L3
    ldz #3                  ; the overlay's number, after the JSR
    jsr ovlTags
    genThree OC_JSR, RT_CALLOVLROUTINE2
    bra OV

L3: ldz #4                  ; past the JSR and the level
    jsr ovlTags
    genThree OC_JSR, RT_CALLOVLROUTINE
    lda pendingAsf
    dec a                   ; the level
    jsr genOneInstruction

OV: lda #0
    sta pendingAsf
    jmp genOvlBytes
.endproc

; An overlay routine's pointer is its thunk's address (ovlCall.s): the
; overlay's number goes in sreg+1, and "ovlthunk" pushes the pointer.
.proc prpOper
    genTwoAbsolute OC_LDA_IMMEDIATE, operand2+1
    genTwoImmediate OC_STA_ZEROPAGE, ZP_SREGL
    lda operand3+1
    cmp #ICODE_CALL_OVERLAY
    bne :+
    ldz #1
    jsr ovlNumTag
    genTwoImmediate OC_LDA_IMMEDIATE, 0
    bra :++
:   genTwoAbsolute OC_LDA_IMMEDIATE, operand3+1
:   genTwoImmediate OC_STA_ZEROPAGE, ZP_SREGH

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
    lda operand3+1
    cmp #ICODE_CALL_OVERLAY
    beq :+
    genThree OC_JSR, RT_PUSHEAX
    rts
:   lda #<strOvlThunk
    ldx #>strOvlThunk
    ldy #LINKADDR_BOTH
    ldz #1
    jsr linkAddressLookup
    genThree OC_JSR, 0
    rts
.endproc
