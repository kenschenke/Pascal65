;
; icodeVariableDeclarations.s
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
.include "asm.inc"

declPtrOffset = 0
localDeclsOffset = declPtrOffset + 4
localVarsOffset = localDeclsOffset + 4

.export icodeVariableDeclarations

.import icodeShortValue, icodeWordValue, icodeCharValue, icodeLongValue
.import icodeBoolValue, icodeRealValue, heapOffset, icodeWriteInstruction
.import icodeOper1Int, icodeOper1Long, icodeOper1String
.import icodeOper1Label, icodeArrayInit, icodeLabel, icodeRecordInit
.import loadStackValue, icodeFormatLabel, countArrayLiterals
.import setRuntimeFeature
.import icodeFormatDeclLabel, icodeFormatBlockLabel

.bss

varIndex: .res 1
declInitLabel: .res 24
; Non-zero if the caller passed localVars and localDecls storage
tracking: .res 1

.data

diStr: .asciiz "di"
lblLibDecl: .asciiz "libdecl"

.code

; This routine expects parameters passed on runtime stack, bottom to top:
;    pointer to storage for local variable types
;    pointer to storage for local variable declarations
;    first declaration
; Number of variables returned in A
;
; The storage is what a routine's cleanup frees its locals from: a byte
; for each constant and variable, and four for each one's declaration,
; plus one entry for a declaration after the last of them. The caller
; sizes it (countLocals in icodeRoutineDeclaration). Null pointers mean
; nothing is recorded: a program's and a unit's variables are never freed.
.proc icodeVariableDeclarations
    lda #0
    sta varIndex
    sta tracking
    ldz #localVarsOffset
    jsr loadStackValue
    jsr isQZero
    beq L1
    inc tracking

    ; Loop through the declarations
L1: ldz #declPtrOffset
    jsr loadStackValue
    jsr isQZero
    bne :+
    jmp DN

    ; Zero out the localVar value for this declaration
:   stq ptr1
    lda #0
    jsr storeLocalVar

    ; Zero out the localDecl value for this declaration
    lda #0
    tax
    tay
    taz
    jsr storeLocalDeclValue

    ldz #decl::kind
    nop
    lda (ptr1),z
    cmp #DECL_CONST
    beq L2
    cmp #DECL_VARIABLE
    beq L2
    jmp NX

L2: ldz #decl::type
    neg
    neg
    nop
    lda (ptr1),z
    jsr getBaseType
    stq ptr2

    ; If this is the return value for a function, skip it.
    ldz #type::flags
    nop
    lda (ptr2),z
    and #TYPE_FLAG_ISRETVAL
    beq :+
    jmp NX

:   ldz #type::kind
    nop
    lda (ptr2),z
    cmp #TYPE_BYTE
    bne :+
    jsr shortValue
    jmp L3
:   cmp #TYPE_SHORTINT
    bne :+
    jsr shortValue
    jmp L3
:   cmp #TYPE_INTEGER
    bne :+
    jsr wordValue
    jmp L3
:   cmp #TYPE_WORD
    bne :+
    jsr wordValue
    jmp L3
:   cmp #TYPE_ENUMERATION
    bne :+
    jsr wordValue
    jmp L3
    ; The base type of an enumeration subrange (see getBaseType)
:   cmp #TYPE_ENUMERATION_VALUE
    bne :+
    jsr wordValue
    jmp L3
:   cmp #TYPE_CHARACTER
    bne :+
    jsr charValue
    jmp L3
:   cmp #TYPE_LONGINT
    bne :+
    jsr longValue
    jmp L3
:   cmp #TYPE_CARDINAL
    bne :+
    jsr longValue
    jmp L3
:   cmp #TYPE_FILE
    bne :+
    jsr fileValue
    jmp L3
:   cmp #TYPE_TEXT
    bne :+
    jsr fileValue
    jmp L3
:   cmp #TYPE_BOOLEAN
    bne :+
    jsr boolValue
    jmp L3
:   cmp #TYPE_POINTER
    bne :+
    lda #0
    tax
    tay
    taz
    jsr icodeWordValue
    jmp L3
:   cmp #TYPE_ROUTINE_POINTER
    bne :+
    lda #0
    tax
    tay
    taz
    jsr icodeLongValue
    jmp L3
:   cmp #TYPE_REAL
    bne :+
    jsr realValue
    jmp L3
:   cmp #TYPE_ARRAY
    bne :+
    jsr arrayValue
    jmp L3
:   cmp #TYPE_RECORD
    bne :+
    jsr recordValue
    jmp L3
:   cmp #TYPE_STRING_VAR
    bne L3
    jsr stringValue

    ; Is this a library declaration?
L3: ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::isLibrary
    nop
    lda (ptr1),z
    beq L4
    ; Only a variable has a slot in the library's jump table
    ; (processJumpTable in codegen). A constant has none.
    ldz #decl::kind
    nop
    lda (ptr1),z
    cmp #DECL_VARIABLE
    bne L4
    ; Write the address of this library declaration
    ; to the library's jump table.
    jsr libraryDecl

L4: inc varIndex

NX: ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::next
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr1
    ldz #declPtrOffset
    ldx #0
:   lda ptr1,x
    nop
    sta (stackPointer),z
    inz
    inx
    cpx #4
    bne :-
    jmp L1

DN: jsr popQ
    jsr popQ
    jsr popQ
    lda varIndex
    rts
.endproc

.proc arrayValue
    lda #LOCALVARS_ARRAY
    jsr storeLocalVar

    lda #0
    sta heapOffset
    sta heapOffset+1

    ldz #type::flags
    nop
    lda (ptr2),z
    and #TYPE_FLAG_ISDYNAMIC
    beq :+
    jsr dynArraySize
    bra L1
:   ldz #type::size+1
    nop
    lda (ptr2),z
    tax
    dez
    nop
    lda (ptr2),z
L1: jsr icodeOper1Int
    lda #IC_NEW
    jsr icodeWriteInstruction

    jsr formatDeclLabel
    lda #<declInitLabel
    ldx #>declInitLabel
    ldy #0
    ldz #0
    stq ptr2
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldq ptr2
    jsr pushQ               ; label
    ldz #decl::type
    neg
    neg
    nop
    lda (ptr1),z
    jsr pushQ               ; type
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr pushQ               ; value
    ldq ptr1
    jsr pushQ               ; declaration
    jsr icodeArrayInit

    ; Copy declInitLabel to icodeLabel
    ldx #0
:   lda declInitLabel,x
    sta icodeLabel,x
    beq :+
    inx
    bne :-

:   jsr icodeOper1Label
    lda #IC_DIA
    jsr icodeWriteInstruction

    ; Save the decl in localDecls
    ldz #declPtrOffset
    jsr loadStackValue
    jsr storeLocalDeclValue

    rts
.endproc

; This routine calculates the heap size of a dynamic array: the 6-byte
; header and an element for each literal it is initialized with.
; The array type is in ptr2. The size is returned in A/X.
.proc dynArraySize
    ; Element size
    ldz #type::subtype
    neg
    neg
    nop
    lda (ptr2),z
    jsr getBaseType
    stq ptr3
    ldz #type::size
    nop
    lda (ptr3),z
    sta intOp2
    inz
    nop
    lda (ptr3),z
    sta intOp2+1

    ; Number of literals
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr countArrayLiterals
    sta intOp1
    stx intOp1+1

    jsr multInt16
    lda #6
    sta intOp2
    lda #0
    sta intOp2+1
    jsr addInt16
    lda intOp1
    ldx intOp1+1
    rts
.endproc

.proc boolValue
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr icodeBoolValue
    rts
.endproc

.proc charValue
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr icodeCharValue
    rts
.endproc

.proc fileValue
    ; A file variable needs the runtime's files package
    lda #RTF_FILES
    jsr setRuntimeFeature
    lda #0
    tax
    tay
    taz
    jsr icodeLongValue
    lda #LOCALVARS_FILE
    jsr storeLocalVar
    rts
.endproc

; This routine writes the address of this library declaration (ptr1)
; to the library's jump table. Its slot is the library's entry
; (icodeExports.s).
.proc libraryDecl
    ldq ptr1
    stq intOp32
    lda #<lblLibDecl
    ldx #>lblLibDecl
    jsr icodeFormatDeclLabel
    jsr icodeOper1Label
    lda #IC_SSP
    jsr icodeWriteInstruction
    rts
.endproc

.proc longValue
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr icodeLongValue
    rts
.endproc

.proc realValue
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr icodeRealValue
    rts
.endproc

.proc recordValue
    lda #LOCALVARS_RECORD
    jsr storeLocalVar

    ldz #type::size+1
    nop
    lda (ptr2),z
    tax
    dez
    nop
    lda (ptr2),z
    jsr icodeOper1Int
    lda #IC_NEW
    jsr icodeWriteInstruction

    lda #0
    sta heapOffset
    sta heapOffset+1

    jsr formatDeclLabel
    lda #<declInitLabel
    ldx #>declInitLabel
    ldy #0
    ldz #0
    stq ptr2
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldq ptr2
    jsr pushQ               ; label
    ldz #decl::type
    neg
    neg
    nop
    lda (ptr1),z
    jsr pushQ               ; type
    ldq ptr1
    jsr pushQ               ; declaration
    jsr icodeRecordInit

    ; Copy declInitLabel to icodeLabel
    ldx #0
:   lda declInitLabel,x
    sta icodeLabel,x
    beq :+
    inx
    bne :-

:   jsr icodeOper1Label
    lda #IC_DIR
    jsr icodeWriteInstruction

    ; Save the decl in localDecls, so the cleanup frees the record's
    ; strings, files and arrays with it
    ldz #declPtrOffset
    jsr loadStackValue
    jsr storeLocalDeclValue
    rts
.endproc

.proc shortValue
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr icodeShortValue
    rts
.endproc

.proc stringValue
    lda #LOCALVARS_DEL
    jsr storeLocalVar

    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::kind
    nop
    lda (ptr1),z
    cmp #DECL_CONST
    beq L1
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr isQZero
    bne L1

    ; Allocate an empty string
    lda #0
    tax
    tay
    taz
    jsr icodeOper1Long
    lda #IC_SST
    jsr icodeWriteInstruction
    rts

L1: ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    stq ptr2
    ldz #expr::kind
    nop
    lda (ptr2),z
    cmp #EXPR_NAME
    bne L2
    ldz #expr::node
    neg
    neg
    nop
    lda (ptr2),z
    stq ptr2
    ldz #symbol::decl
    neg
    neg
    nop
    lda (ptr2),z
    stq ptr2
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr2),z
    stq ptr2

L2: ldz #expr::value
    neg
    neg
    nop
    lda (ptr2),z
    jsr icodeOper1String
    lda #IC_SST
    jsr icodeWriteInstruction
    rts
.endproc

.proc wordValue
    ldz #declPtrOffset
    jsr loadStackValue
    stq ptr1
    ldz #decl::value
    neg
    neg
    nop
    lda (ptr1),z
    jsr icodeWordValue
    rts
.endproc

; This routine formats the label of the declaration block of the
; declaration in declPtr in declInitLabel. A unit's interface variable's
; is the unit's entry (icodeExports.s), which another module can use. A
; library's isn't.
.proc formatDeclLabel
    ldz #declPtrOffset
    jsr loadStackValue
    stq intOp32
    lda #<diStr
    ldx #>diStr
    jsr icodeFormatBlockLabel
    ldx #0
:   lda icodeLabel,x
    sta declInitLabel,x
    beq :+
    inx
    bne :-
:   rts
.endproc

; Stores the value in Q in the localDecl for the varIndex, unless nothing
; is recorded (tracking). The entry is varIndex * 4 bytes in, which needs
; 16 bits past 63 entries.
.proc storeLocalDeclValue
    stq ptr4
    lda tracking
    bne :+
    rts

:   ldz #localDeclsOffset
    jsr loadStackValue
    stq ptr2

    lda #0
    sta tmp2
    lda varIndex
    asl a
    rol tmp2
    asl a
    rol tmp2
    clc
    adc ptr2
    sta ptr2
    lda tmp2
    adc ptr2+1
    sta ptr2+1
    lda ptr2+2
    adc #0
    sta ptr2+2
    lda ptr2+3
    adc #0
    sta ptr2+3

    ldz #0
    ldx #0
:   lda ptr4,x
    nop
    sta (ptr2),z
    inz
    inx
    cpx #4
    bne :-
    rts
.endproc

; Stores the LOCALVARS_* in A in the localVar for the varIndex, unless
; nothing is recorded (tracking). Keeps ptr1 and ptr2.
.proc storeLocalVar
    ldx tracking
    bne :+
    rts

:   pha
    ldz #localVarsOffset
    jsr loadStackValue
    stq ptr3
    pla
    ldz varIndex
    nop
    sta (ptr3),z
    rts
.endproc
