;
; icodeExpr.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

.include "ast.inc"
.include "icode.inc"
.include "asmlib.inc"
.include "zeropage.inc"
.include "4510macros.inc"
.include "cbm_kernal.inc"

symPtrOffset = 0
isReadOffset = symPtrOffset + 4
exprOffset = isReadOffset + 1

.export icodeExpr, icodeExprRead

.import loadStackValue, getExprTypeKind, icodeIntOrRealMath
.import icodeFormatDeclLabel
.import icodeOper1Short, icodeOper2Short, icodeOper3Short, icodeWriteInstruction
.import icodeSubroutineCall, icodeCompExpr, getExprType, icodeStringValue
.import lblRoutineEnter, icodeFormatLabel, icodeOper1Label, icodeVar

.import icodeBoolValue, icodeShortValue, icodeWordValue, icodeLongValue, icodeRealValue
.import icodeCharValue, icodeOper1Word, getTypeSize, declBlockLabel
.import isStructByAddr, icodeOper1PString

.bss

rightType: .res .sizeof(type)
castTargetKind: .res 1
castSourceKind: .res 1     ; What a cast converts from (exprCast)
castSize: .res 1           ; The size of what it converts to
negateKind: .res 1         ; The type kind of a negation (exprNegate)
symPtr: .res 4
isByRef: .res 1
asgKind: .res 1             ; DCA's kind (structAssign)

.code

; Parameters on stack, bottom to top:
;    expression ptr
;    isRead
.proc icodeExpr
    jmp icodeExprPvt
.endproc

; Expression in Q
.proc icodeExprRead
    jsr pushQ
    lda #1
    jsr pushA
    ; Fall through to icodeExprPvt
.endproc

; Parameters on stack, bottom to top:
;    expression ptr
;    isRead: 1 for the expression's value, 0 for the address of the
;            variable it names (to write to or pass by reference)
.proc icodeExprPvt
    jsr pushQZero               ; symPtr

    ldz #exprOffset
    jsr loadStackValue
    stq ptr1
    ldz #expr::kind
    nop
    lda (ptr1),z
    cmp #EXPR_ADD
    bne :+
    jsr exprAdd
    jmp DN
:   cmp #EXPR_SUB
    bne :+
    jsr exprSubMul
    jmp DN
:   cmp #EXPR_MUL
    bne :+
    jsr exprSubMul
    jmp DN
:   cmp #EXPR_CALL
    bne :+
    ldq ptr1
    jsr icodeSubroutineCall
    jmp DN
:   cmp #EXPR_DIVINT
    bne :+
    lda #IC_DVI
    jsr trinaryMathCall
    jmp DN
:   cmp #EXPR_BITWISE_AND
    bne :+
    lda #IC_BWA
    jsr trinaryMathCall
    jmp DN
:   cmp #EXPR_BITWISE_OR
    bne :+
    lda #IC_BWO
    jsr trinaryMathCall
    jmp DN
:   cmp #EXPR_BITWISE_LSHIFT
    bne :+
    lda #IC_BSL
    jsr trinaryMathCall
    jmp DN
:   cmp #EXPR_BITWISE_RSHIFT
    bne :+
    lda #IC_BSR
    jsr trinaryMathCall
    jmp DN
:   cmp #EXPR_BITWISE_XOR
    bne :+
    lda #IC_BWX
    jsr trinaryMathCall
    jmp DN
:   cmp #EXPR_EQ
    bne :+
    ldq ptr1
    jsr icodeCompExpr
    jmp DN
:   cmp #EXPR_LT
    bne :+
    ldq ptr1
    jsr icodeCompExpr
    jmp DN
:   cmp #EXPR_LTE
    bne :+
    ldq ptr1
    jsr icodeCompExpr
    jmp DN
:   cmp #EXPR_GT
    bne :+
    ldq ptr1
    jsr icodeCompExpr
    jmp DN
:   cmp #EXPR_GTE
    bne :+
    ldq ptr1
    jsr icodeCompExpr
    jmp DN
:   cmp #EXPR_NE
    bne :+
    ldq ptr1
    jsr icodeCompExpr
    jmp DN
:   cmp #EXPR_DIV
    bne :+
    lda #IC_DIV
    jsr exprDivMod
    jmp DN
:   cmp #EXPR_MOD
    bne :+
    lda #IC_MOD
    jsr exprDivMod
    jmp DN
:   cmp #EXPR_AND
    bne :+
    lda #IC_AND
    jsr exprAndOr
    jmp DN
:   cmp #EXPR_OR
    bne :+
    lda #IC_ORA
    jsr exprAndOr
    jmp DN
:   cmp #EXPR_NOT
    bne :+
    jsr exprNot
    jmp DN
:   cmp #EXPR_ASSIGN
    bne :+
    jsr exprAssign
    jmp DN
:   cmp #EXPR_POINTER
    bne :+
    jsr exprPointer
    jmp DN
:   cmp #EXPR_ADDRESS_OF
    bne :+
    jsr exprAddressOf
    jmp DN
:   cmp #EXPR_CAST
    bne :+
    jsr exprCast
    jmp DN
:   cmp #EXPR_NEGATE
    bne :+
    jsr exprNegate
    jmp DN
:   cmp #EXPR_BOOLEAN_LITERAL
    bne :+
    ldq ptr1
    jsr icodeBoolValue
    jmp DN
:   cmp #EXPR_BYTE_LITERAL
    bne :+
    ldq ptr1
    jsr icodeShortValue
    jmp DN
:   cmp #EXPR_WORD_LITERAL
    bne :+
    ldq ptr1
    jsr icodeWordValue
    jmp DN
:   cmp #EXPR_DWORD_LITERAL
    bne :+
    ldq ptr1
    jsr icodeLongValue
    jmp DN
:   cmp #EXPR_REAL_LITERAL
    bne :+
    ldq ptr1
    jsr icodeRealValue
    lda #TYPE_REAL
    jmp DN
:   cmp #EXPR_CHARACTER_LITERAL
    bne :+
    ldq ptr1
    jsr icodeCharValue
    jmp DN
:   cmp #EXPR_NAME
    bne :+
    jsr exprName
    jmp DN
:   cmp #EXPR_SUBSCRIPT
    bne :+
    jsr exprSubscript
    jmp DN
:   cmp #EXPR_FIELD
    bne :+
    jsr exprField
    jmp DN
:   cmp #EXPR_STRING_LITERAL
    bne DN
    ldz #expr::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr icodeStringValue
    lda #TYPE_STRING_LITERAL

DN: pha
    jsr popQ                    ; symPtr
    jsr popA                    ; isRead
    jsr popQ                    ; expression
    pla
    rts
.endproc

.proc exprAdd
    ; Check if the left and right operands are both concatenation operands:
    ;    * character
    ;    * string
    ;    * array of characters
    ldz #expr::left
    jsr getChildExpr
    jsr isConcatOperand
    bne L1
    ldz #expr::right
    jsr getChildExpr
    jsr isConcatOperand
    bne L1

    ; String concatenation
    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead
    ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead
    ldz #expr::left
    jsr getChildExpr
    jsr getExprTypeKind
    jsr icodeOper1Short
    ldz #expr::right
    jsr getChildExpr
    jsr getExprTypeKind
    jsr icodeOper2Short
    lda #IC_CCT
    jsr icodeWriteInstruction
    lda #TYPE_STRING_OBJ
    rts

L1: ldz #exprOffset
    jsr loadStackValue
    jsr icodeIntOrRealMath
    rts
.endproc

.proc exprAddressOf
    ldz #expr::left
    jsr getChildExpr
    jsr getExprTypeKind
    cmp #TYPE_RECORD
    beq L1
    lda #0
    bra L2
L1: lda #1
L2: pha
    ldz #expr::left
    jsr getChildExpr
    jsr pushQ
    pla
    jsr pushA
    jsr icodeExprPvt

    ldz #expr::left
    jsr getChildExpr
    jsr getExprTypeKind
    cmp #TYPE_PROCEDURE
    beq RT
    cmp #TYPE_FUNCTION
    beq RT

    lda #TYPE_ADDRESS
    rts

RT: lda #TYPE_ROUTINE_ADDRESS
    rts
.endproc

; This routine generates icode for an explicit type-cast expression
; (TypeName(expr)), rewritten by the type checker into an EXPR_CAST
; node whose left child is the expression being cast and whose own
; evalTypeKind is the target (cast-to) type.
;
; The runtime's conversion to a smaller integer leaves the value's upper
; bytes, so Byte(-2) is still $FFFFFFFE on the stack. A routine's
; parameter isn't converted to its type (only a library's is), so a
; larger one read them: Twice(Byte(l)) passed $FFFE to a Word. A cast to
; a smaller integer is converted again, to the 32-bit integer of its
; sign, which clears or sign-extends them, and stays the cast's type.
.proc exprCast
    ldz #exprOffset
    jsr loadStackValue
    jsr getExprTypeKind
    sta castTargetKind

    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead            ; A = the operand's current type kind

    cmp castTargetKind
    beq DN                       ; already the target type; nothing to convert

    sta castSourceKind
    jsr icodeOper1Short
    lda castTargetKind
    jsr icodeOper2Short
    lda #IC_CVI
    jsr icodeWriteInstruction

    ; Is it an integer smaller than what it was cast from?
    lda castTargetKind
    jsr getTypeSize
    beq DN                       ; not an integer
    cmp #4
    beq DN
    sta castSize
    lda castSourceKind
    jsr getTypeSize
    cmp castSize
    bcc DN
    beq DN

    lda castTargetKind
    jsr icodeOper1Short
    ldx #TYPE_CARDINAL
    lda castTargetKind
    cmp #TYPE_SHORTINT
    beq :+
    cmp #TYPE_INTEGER
    bne :++
:   ldx #TYPE_LONGINT
:   txa
    jsr icodeOper2Short
    lda #IC_CVI
    jsr icodeWriteInstruction

DN: lda castTargetKind
    rts
.endproc

.proc exprAndOr
    pha                 ; Save the operation type

    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead

    ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead

    pla
    jsr icodeWriteInstruction
    ; The result's kind, the type checker's. A was whatever
    ; icodeWriteInstruction left, and a comparison takes its operands'.
    ldz #exprOffset
    jsr loadStackValue
    jmp getExprTypeKind
.endproc

.proc exprAssign
    ; A whole record or array is copied by the runtime (assignDecl), with
    ; its declaration block
    ldz #expr::left
    jsr getChildExpr
    jsr getExprType
    jsr getBaseType
    stq ptr1
    ldz #type::kind
    nop
    lda (ptr1),z
    ldx #ARRAYDECL_RECORD
    cmp #TYPE_RECORD
    beq structAssign
    cmp #TYPE_ARRAY
    bne :+
    ldx #ARRAYDECL_ARRAY
    ldz #type::flags
    nop
    lda (ptr1),z
    and #TYPE_FLAG_ISDYNAMIC
    beq structAssign
    ldx #ARRAYDECL_ARRAY | ASSIGN_DYNAMIC
    bra structAssign

    ; The value on the stack, then the address of the variable it's
    ; stored in
:   ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead

    ldz #expr::left
    jsr getChildExpr
    jsr pushQ
    lda #0
    jsr pushA
    jsr icodeExprPvt

    ldz #expr::left
    jsr getChildExpr
    jsr getExprTypeKind
    jsr icodeOper1Short

    ldz #expr::right
    jsr getChildExpr
    jsr getExprTypeKind
    jsr icodeOper2Short

    lda #IC_SET
    jsr icodeWriteInstruction

    lda #TYPE_VOID
    rts
.endproc

; This routine writes a whole record or array assignment: the source's
; address, then the target, then DCA with the declaration block's label
; and the kind in X (as RT_ASSIGNDECL takes it). A record's or static
; array's target is its data's address (read, isRead 1): it is copied in
; place, inline in a field or element too. A dynamic array's is its slot
; (isRead 0), which gets the new block, as SAL's does. The block is the
; left's, or the right's if the left starts at p^ (the type checker
; refused an assignment where neither has one).
.proc structAssign
    stx asgKind
    ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead

    ldz #expr::left
    jsr getChildExpr
    jsr pushQ
    ldx #1
    lda asgKind
    bpl :+
    dex
:   txa
    jsr pushA
    jsr icodeExprPvt

    ldz #expr::left
    jsr getChildExpr
    jsr declBlockLabel
    bcc :+
    ldz #expr::right
    jsr getChildExpr
    jsr declBlockLabel
:   jsr icodeOper1Label
    lda asgKind
    jsr icodeOper2Short
    lda #IC_DCA
    jsr icodeWriteInstruction

    lda #TYPE_VOID
    rts
.endproc

.proc exprDivMod
    pha                 ; Save the operation type

    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead

    ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead

    ldz #expr::left
    jsr getChildExpr
    jsr getExprTypeKind
    jsr icodeOper1Short

    ldz #expr::right
    jsr getChildExpr
    jsr getExprTypeKind
    jsr icodeOper2Short
    pla
    jsr icodeWriteInstruction

    ldz #exprOffset
    jsr loadStackValue
    stq ptr1
    ldz #expr::kind
    nop
    lda (ptr1),z
    cmp #EXPR_DIV
    bne :+
    lda #TYPE_REAL
    rts
:   ldz #expr::left
    jsr getChildExpr
    jsr getExprTypeKind
    rts
.endproc

.proc exprField
    ; First, look up the left expression. If it's also a subscript or field,
    ; it needs to be processed first.
    ldz #expr::left
    jsr getChildExpr
    jsr getExprType
    stq ptr1
    ldz #type::subtype
    neg
    neg
    nop
    lda (ptr1),z
    jsr isQZero
    beq :+
    stq ptr1
:   ldz #type::kind
    nop
    lda (ptr1),z
    cmp #TYPE_DECLARED
    bne :+
    ldz #type::name
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr4
    jsr scopeLookup
    stq ptr1
    ldz #symbol::type
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
:   ldz #type::symtab
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr3

    ldz #expr::right
    jsr getChildExpr
    stq ptr2
    ldz #expr::name
    neg
    neg
    nop
    lda (ptr2),z
    stq ptr4

    ldq ptr3
    stq ptr1

    jsr symtabLookup
    stq ptr1

    ldz #symPtrOffset
    ldx #0
:   lda ptr1,x
    nop
    sta (stackPointer),z
    inz
    inx
    cpx #4
    bne :-

    ; The record's address: the value of a name (a record variable holds
    ; its heap address) or of the pointer to the record (p^.x). A
    ; subscript or field is the address of the record in the array or
    ; record holding it.
    ldz #expr::left
    jsr getChildExpr
    stq ptr1
    ldz #expr::kind
    nop
    lda (ptr1),z
    cmp #EXPR_POINTER
    bne :+
    ldz #expr::left
    neg
    neg
    nop
    lda (ptr1),z
    bra RD                      ; The pointer's value
:   cmp #EXPR_NAME
    beq :+
    ldq ptr1
    jsr pushQ
    lda #0
    jsr pushA
    jsr icodeExpr
    bra L1
:   ldq ptr1
RD: jsr icodeExprRead

L1: ldz #symPtrOffset
    jsr loadStackValue
    stq ptr1

    ldz #symbol::offset
    nop
    lda (ptr1),z
    beq :+
    jsr icodeOper1Short
    lda #IC_PSH
    jsr icodeWriteInstruction
    lda #TYPE_WORD
    jsr icodeOper1Short
    lda #TYPE_WORD
    jsr icodeOper2Short
    lda #TYPE_WORD
    jsr icodeOper3Short
    lda #IC_ADD
    jsr icodeWriteInstruction
:   ldz #expr::right
    jsr getChildExpr
    jsr getExprTypeKind
    pha
    ldz #isReadOffset
    nop
    lda (stackPointer),z
    beq :+
    pla
    pha
    cmp #TYPE_RECORD
    beq :+                      ; An embedded record is at its address
    cmp #TYPE_ARRAY
    bne MM
    ; So is an embedded array. Its header is at its address: read as a
    ; pointer (MEM), its low bound sent a comparison to address 1.
    ldz #expr::right
    jsr getChildExpr
    jsr getExprType
    jsr getBaseType
    stq ptr1
    ldz #type::flags
    nop
    lda (ptr1),z
    and #TYPE_FLAG_ISDYNAMIC
    beq :+
    pla
    pha
MM: jsr icodeOper1Short
    lda #IC_MEM
    jsr icodeWriteInstruction
:   pla
    rts
.endproc

.proc exprName
    lda #0
    tax
:   sta rightType,x
    inx
    cpx #.sizeof(type)
    bne :-

    ldz #expr::name
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr4
    jsr scopeLookupParent
    jsr isQZero
    beq L1
    stq ptr1
    stq symPtr
    ldz #symbol::type
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    ldz #0
    ldx #0
:   nop
    lda (ptr1),z
    sta rightType,x
    inz
    inx
    cpx #.sizeof(type)
    bne :-
    ; Clear the CLONED flag
    lda #TYPE_FLAG_ISCLONED
    eor #$ff
    and rightType+type::flags
    sta rightType+type::flags
L1: lda rightType+type::flags
    bne L2
    ldz #exprOffset
    jsr loadStackValue
    stq ptr1
    ldz #expr::name
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr4
    jsr scopeLookup
    jsr isQZero
    beq L2
    stq ptr1
    stq symPtr
    ldz #symbol::type
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    ldz #0
    ldx #0
:   nop
    lda (ptr1),z
    sta rightType,x
    inx
    inz
    cpx #.sizeof(type)
    bne :-
L2: lda rightType
    cmp #TYPE_DECLARED
    bne L3
    lda rightType+type::flags
    pha
    ldq rightType+type::name
    stq ptr4
    jsr scopeLookup
    stq ptr1
    ldz #symbol::type
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    ldz #0
    ldx #0
:   nop
    lda (ptr1),z
    sta rightType,x
    inx
    inz
    cpx #.sizeof(type)
    bne :-
    pla
    sta rightType+type::flags

    ; A variable of a subrange type is read and written as its subrange's
    ; integer, character or enumeration type
L3: lda rightType
    cmp #TYPE_SUBRANGE
    bne LS
    ldq rightType+type::subtype
    jsr isQZero
    beq LS
    jsr getBaseType
    stq ptr1
    ldz #type::kind
    nop
    lda (ptr1),z
    cmp #TYPE_ENUMERATION_VALUE ; An enumeration subrange (see getBaseType)
    bne :+
    lda #TYPE_ENUMERATION
:   sta rightType

LS: lda rightType+type::flags
    and #TYPE_FLAG_ISRETVAL
    beq :+
    ; A function's result in its own body. RET is the result's address,
    ; so reading it (isRead) reads the memory there, as a Var parameter's.
    lda #IC_PSH
    jsr CHROUT
    lda #IC_RET
    jsr CHROUT
    ldz #isReadOffset
    nop
    lda (stackPointer),z
    beq RD
    lda rightType
    jsr icodeOper1Short
    lda #IC_MEM
    jsr icodeWriteInstruction
RD: jmp DN
:   ldq symPtr
    stq ptr1
    ldz #symbol::decl
    neg
    neg
    nop
    lda (ptr1),z
    jsr isQZero
    beq :+
    stq ptr1
    ldz #decl::kind
    nop
    lda (ptr1),z
    cmp #DECL_VARIABLE
    beq L4
    cmp #DECL_CONST
    bne NC
    ; A constant's value is written where it's read (constValue). It has
    ; no slot, so it has no address: the type checker refuses @ of one,
    ; a Var argument and an assignment to one.
    jsr constValue
    jmp DN
    ; A routine. One with no code is in a library or a unit loaded from
    ; its TPU, whose symbols name the interface's declarations, not the
    ; bodies: it isn't a constant.
NC: lda rightType
    cmp #TYPE_FUNCTION
    beq L4
    cmp #TYPE_PROCEDURE
    beq L4
    ldz #decl::code
    neg
    neg
    nop
    lda (ptr1),z
    jsr isQZero
    bne L4
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    ldz #expr::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr icodeOper1Word
    lda #IC_PSH
    jsr icodeWriteInstruction
    jmp DN
L4: lda rightType
:   cmp #TYPE_FUNCTION
    beq L5
    cmp #TYPE_PROCEDURE
    beq L5
    jmp L6

    ; Function or procedure
L5: ldq symPtr
    stq ptr1
    ldz #symbol::decl
    neg
    neg
    nop
    lda (ptr1),z
    stq intOp32
    lda #<lblRoutineEnter
    ldx #>lblRoutineEnter
    jsr icodeFormatDeclLabel
    jsr icodeOper1Label
    ; Its level, 2 if its symbol has none, as a call takes it (NP in
    ; icodeRoutineCall.s): a TPU unit's routine has no body to set it
    ldq symPtr
    stq ptr1
    ldz #symbol::level
    nop
    lda (ptr1),z
    bne :+
    lda #2
:   jsr icodeOper2Short
    ; An overlay routine's address is its thunk's, wherever @ is
    ; (ovlmgr.inc in linkerasm)
    ldq symPtr
    stq ptr1
    ldz #symbol::flags
    nop
    lda (ptr1),z
    and #SYMBOL_FLAG_OVERLAY
    beq :+
    lda #ICODE_CALL_OVERLAY
:   jsr icodeOper3Short
    lda #IC_PRP
    jsr icodeWriteInstruction
    jmp DN

L6: ldq rightType+type::subtype
    jsr isQZero
    beq :+
    lda rightType
    cmp #TYPE_POINTER
    bne :+
    ldq rightType+type::subtype
    stq ptr1
    ldz #type::flags
    nop
    lda (ptr1),z
    bra L7
:   lda rightType+type::flags

    ; Flags in A
L7: and #TYPE_FLAG_ISBYREF
    sta isByRef
    beq RB
    ; A Var parameter of a record or static array holds its data's
    ; address (passByReference), so it's read as a value parameter
    ldz #exprOffset
    jsr loadStackValue
    jsr isStructByAddr
    bcc RB
    lda #0
    sta isByRef

RB: ldz #isReadOffset
    nop
    lda (stackPointer),z
    beq NR

    lda #IC_VVR
    ldx isByRef
    bne IV
    lda #IC_VDR
    bra IV

    ; Not isRead
NR: lda #IC_VVW
    ldx isByRef
    bne IV
    lda #IC_VDW

IV: jsr pushA               ; operation
    lda rightType
    jsr pushA               ; kind
    ldq symPtr
    stq ptr1
    ldz #symbol::level
    nop
    lda (ptr1),z
    jsr pushA               ; level
    ldz #symbol::offset
    nop
    lda (ptr1),z
    jsr pushA               ; offset
    jsr icodeVar

    lda isByRef
    beq DN
    ldz #isReadOffset
    nop
    lda (stackPointer),z
    beq DN

    lda rightType
    jsr icodeOper1Short
    lda #IC_MEM
    jsr icodeWriteInstruction

DN: lda rightType
    rts
.endproc

; This routine writes the value of the constant whose declaration is in
; ptr1: its literal, as it would push it into a slot
; (icodeVariableDeclarations), by its type in rightType. The read is of
; that type, which exprName returns. A String constant's literal has its
; length first (IC_PST), so its address is a String's, which nothing
; frees or writes.
.proc constValue
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr2
    lda rightType
    cmp #TYPE_BYTE
    beq SV
    cmp #TYPE_SHORTINT
    beq SV
    cmp #TYPE_CHARACTER
    beq CV
    cmp #TYPE_BOOLEAN
    beq BV
    cmp #TYPE_LONGINT
    beq LV
    cmp #TYPE_CARDINAL
    beq LV
    cmp #TYPE_REAL
    beq RV
    cmp #TYPE_STRING_VAR
    beq ST
    ; Integer, Word and nil
    ldq ptr2
    jmp icodeWordValue
SV: ldq ptr2
    jmp icodeShortValue
CV: ldq ptr2
    jmp icodeCharValue
BV: ldq ptr2
    jmp icodeBoolValue
LV: ldq ptr2
    jmp icodeLongValue
RV: ldq ptr2
    jmp icodeRealValue
ST: ldz #expr::value
    neg
    neg
    nop
    lda (ptr2),z
    jsr icodeOper1PString
    lda #IC_PSH
    jmp icodeWriteInstruction
.endproc

; This routine negates the expression's operand. The typecheck gave the
; expression a signed type, which can be wider than the operand's
; (an unsigned operand). The operand is converted to it, then negated.
; The result's type kind is returned in A.
.proc exprNegate
    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead       ; A = the operand's type kind
    pha
    ; Read only now: the operand could be another negation
    jsr getEvalTypeKind
    sta negateKind
    pla
    cmp negateKind
    beq :+
    jsr icodeOper1Short     ; from the operand's type
    lda negateKind
    jsr icodeOper2Short     ; to the result's
    lda #IC_CVI
    jsr icodeWriteInstruction
:   lda negateKind
    jsr icodeOper1Short
    lda #IC_NEG
    jsr icodeWriteInstruction
    lda negateKind
    rts
.endproc

.proc exprNot
    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead

    ldz #expr::left
    jsr getChildExpr
    jsr getExprTypeKind
    pha
    cmp #TYPE_BOOLEAN
    bne :+
    lda #IC_NOT
    jsr icodeWriteInstruction
    pla
    rts
:   pla
    pha
    jsr icodeOper1Short
    lda #IC_BWC
    jsr icodeWriteInstruction
    pla
    rts
.endproc

; The pointer's value is the address of the variable it points to. That is
; the address of p^ (isRead 0: p^ := x, p^ passed to a Var parameter), and
; reading p^ reads (MEM) the variable there. A pointer to a record holds
; the record's address (@ of a record is its heap address), so reading it
; reads nothing. The pointed-to type kind is returned in A.
.proc exprPointer
    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead           ; The pointer's value

    ldz #expr::left
    jsr getChildExpr
    jsr getExprType
    stq ptr1
    ldz #type::subtype
    neg
    neg
    nop
    lda (ptr1),z
    jsr getBaseType
    stq ptr1
    ldz #type::kind
    nop
    lda (ptr1),z
    pha
    ldz #isReadOffset
    nop
    lda (stackPointer),z
    beq L1                      ; Branch if the address is wanted

    pla
    pha
    cmp #TYPE_RECORD
    beq L1
    jsr icodeOper1Short
    lda #IC_MEM
    jsr icodeWriteInstruction

L1: pla
    rts
.endproc

.proc exprSubMul
    ldq ptr1
    jsr icodeIntOrRealMath
    rts
.endproc

.proc exprSubscript
    ; First, look up the left expression. If it's also a subscript or a field,
    ; it needs to be processed first.
    ldz #expr::left
    jsr getChildExpr
    stq ptr1
    ldz #expr::evalType
    neg
    neg
    nop
    lda (ptr1),z
    jsr getBaseType
    stq ptr2
    ldz #type::kind
    nop
    lda (ptr2),z
    cmp #TYPE_STRING_VAR
    bne L1
    ldz #isReadOffset
    nop
    lda (stackPointer),z
    beq :+
    ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead
    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead
    lda #IC_SSR
    jsr icodeWriteInstruction
    lda #TYPE_CHARACTER         ; A character of the string
    rts
:   ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead
    ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead
    lda #IC_SSW
    jsr icodeWriteInstruction
    lda #TYPE_CHARACTER
    rts

L1: ldz #expr::kind
    nop
    lda (ptr1),z
    ; A name, a record field and a subscript are all looked up
    ; as an address (isRead 0).
    cmp #EXPR_NAME
    beq :+
    ; Look up the array index
    ldz #expr::left
    jsr getChildExpr
    ; If the left is a record field or a subscript, isRead should be 0.
    ; Otherwise, it should be 1.
    stq ptr1
    ldz #expr::kind
    nop
    lda (ptr1),z
    cmp #EXPR_FIELD
    beq :+
    cmp #EXPR_SUBSCRIPT
    bne LF
:   ldq ptr1
    jsr pushQ
    lda #0
    jsr pushA
    jsr icodeExpr
    bra LR
LF: ldq ptr1
    jsr icodeExprRead
    ; Put the address of the array variable into ptr1
LR: ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead

L2: ldz #expr::right
    jsr getChildExpr
    stq ptr1
    ldz #expr::evalTypeKind
    nop
    lda (ptr1),z
    jsr icodeOper1Short
    lda #IC_AIX
    jsr icodeWriteInstruction

    ; if (isRead)
    ldz #isReadOffset
    nop
    lda (stackPointer),z
    bne :+
    rts

:   ldz #expr::left
    jsr getChildExpr
    jsr getExprType
    stq ptr1
    ldz #type::kind
    nop
    lda (ptr1),z
    cmp #TYPE_DECLARED
    bne :+
    ldq ptr1
    jsr getBaseType
    stq ptr1
:   ldz #type::subtype
    neg
    neg
    nop
    lda (ptr1),z
    jsr getBaseType
    stq ptr1
    ldz #type::kind
    nop
    lda (ptr1),z
    ; A record or array element is at its address (aa[i] of an array of
    ; arrays read whole; aa[i, j] subscripts aa[i], whose element is
    ; the inner array's)
    cmp #TYPE_ARRAY
    beq :+
    cmp #TYPE_RECORD
    beq :+
    pha
    jsr icodeOper1Short
    lda #IC_MEM
    jsr icodeWriteInstruction
    pla
:   rts
.endproc

; This little helper routine gets either the left or right
; child expression. expr::left or expr::right is passed in Z.
.proc getChildExpr
    phz
    ldz #exprOffset
    jsr loadStackValue
    stq ptr1
    plz
    neg
    neg
    nop
    lda (ptr1),z
    rts
.endproc

; This routine gets the type kind of the evaluation type
; The type kind is returned in A.
.proc getEvalTypeKind
    ldz #exprOffset
    jsr loadStackValue
    stq ptr1
    ldz #expr::evalTypeKind
    nop
    lda (ptr1),z
    rts
.endproc

.proc trinaryMathCall
    pha             ; Save the math operation

    ldz #expr::left
    jsr getChildExpr
    jsr icodeExprRead

    ldz #expr::right
    jsr getChildExpr
    jsr icodeExprRead

    ldz #expr::left
    jsr getChildExpr
    jsr getExprTypeKind
    jsr icodeOper1Short

    ldz #expr::right
    jsr getChildExpr
    jsr getExprTypeKind
    jsr icodeOper2Short

    jsr getEvalTypeKind
    jsr icodeOper3Short

    pla
    jsr icodeWriteInstruction
    jsr getEvalTypeKind
    rts
.endproc
