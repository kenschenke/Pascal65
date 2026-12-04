;
; checkStructAssign.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The assignment of a whole record or array (plans/structassign.md)

.include "ast.inc"
.include "error.inc"
.include "asmlib.inc"
.include "zeropage.inc"
.include "4510macros.inc"

; checkStructAssign's parameters
exprOffset = 0
resultTypeOffset = exprOffset + 4
rightTypeOffset = resultTypeOffset + 4
leftTypeOffset = rightTypeOffset + 4

; isSameType's parameters
type2Offset = 0
type1Offset = type2Offset + 4

.export checkStructAssign, isSameType, pathHasRoot

.import loadStackValue, typeCheckError, isDynamicArray
.import loadQPtr1, loadQPtr2, loadQPtr3

.bss

leftKind: .res 1
leftDyn: .res 1             ; isDynamicArray of the left
fields1: .res 4             ; the first record type's fields, for isSameType

.code

; This routine checks the assignment of a whole record or array. The run
; time copies it (a deep copy), so both sides must have the same type:
;
;   - A record must be the same record type: the same symbol table.
;   - Arrays must both be static or both dynamic (errStaticDynArrayMismatch),
;     with the same element type and, if static, the same bounds. They
;     needn't be the same declared type.
;   - The type can't hold a file, which a copy would share.
;   - The run time copies with the declaration block of one side, which
;     icode names from a path that starts at a variable or parameter. A
;     path that starts at p^ has none, so one side must have one
;     (errPointerCopy).
;
; Anything else is errIncompatibleAssignment. The result's kind is the
; left's, or TYPE_VOID after an error.
;
; Parameters on the runtime stack, bottom to top:
;    The left's type (its base type, as evalAssign leaves it)
;    The right's type
;    The assignment's result type
;    The assignment expression
.proc checkStructAssign
    ldz #leftTypeOffset
    jsr loadStackValue
    stq ptr1
    ldz #type::kind
    nop
    lda (ptr1),z
    sta leftKind
    ldz #rightTypeOffset
    jsr loadStackValue
    stq ptr2
    ldz #type::kind
    nop
    lda (ptr2),z
    cmp leftKind
    bne ER

    ; Arrays must both be static or both dynamic
    cmp #TYPE_ARRAY
    bne SM
    ldz #leftTypeOffset
    jsr loadStackValue
    jsr isDynamicArray
    sta leftDyn
    ldz #rightTypeOffset
    jsr loadStackValue
    jsr isDynamicArray
    cmp leftDyn
    beq SM
    lda #errStaticDynArrayMismatch
    bra EV

    ; The same type
SM: ldz #leftTypeOffset
    jsr loadStackValue
    jsr pushQ
    ldz #rightTypeOffset+4
    jsr loadStackValue
    jsr pushQ
    jsr isSameType
    bne ER

    ; With no file in it
    ldz #leftTypeOffset
    jsr loadStackValue
    jsr typeHasFile
    bcs ER

    ; One side must start at a variable or parameter
    ldz #exprOffset
    jsr loadStackValue
    stq ptr1
    ldz #expr::left
    jsr loadQPtr1
    jsr pathHasRoot
    beq OK
    ldz #exprOffset
    jsr loadStackValue
    stq ptr1
    ldz #expr::right
    jsr loadQPtr1
    jsr pathHasRoot
    beq OK
    lda #errPointerCopy
    bra EV

OK: lda leftKind
    bra RK

ER: lda #errIncompatibleAssignment
EV: jsr typeCheckError
    lda #TYPE_VOID
RK: pha
    ldz #resultTypeOffset
    jsr loadStackValue
    stq ptr1
    pla
    ldz #type::kind
    nop
    sta (ptr1),z
    jsr popQ
    jsr popQ
    jsr popQ
    jmp popQ
.endproc

; This routine returns with Z set if the two types on the runtime stack
; are the same, and pops them. Either can be a type name, a type or an
; expression's type (see evalName). They are the same if:
;
;   - their base types are the same kind, and
;   - a record has the same fields (getRecordFields): every copy of a
;     record type shares its list of fields (typeClone). Its symbol table
;     isn't shared: a field's type, such as o.sub's, can have a table of
;     its own.
;   - an enumeration has the same values (getEnumValues), and
;   - arrays are both static or both dynamic, have the same element type
;     and, if static, the same index type and limits (the limits' kinds
;     and values, as checkArraysSameType compares them).
;
; It calls itself for an array's element type. It keeps nothing in BSS
; across that call: each type is replaced by its base type on the stack.
;
; Parameters on the runtime stack, bottom to top:
;    The first type
;    The second type
.proc isSameType
    ldz #type1Offset
    jsr rebaseOnStack
    ldz #type2Offset
    jsr rebaseOnStack
    jsr loadTypes
    ldz #type::kind
    nop
    lda (ptr1),z
    nop
    cmp (ptr2),z
    lbne NO
    cmp #TYPE_RECORD
    beq RC
    cmp #TYPE_ENUMERATION
    beq EN
    cmp #TYPE_ARRAY
    lbne YS

    ; Both static or both dynamic
    ldz #type::flags
    nop
    lda (ptr1),z
    nop
    eor (ptr2),z
    and #TYPE_FLAG_ISDYNAMIC
    lbne NO
    nop
    lda (ptr1),z
    and #TYPE_FLAG_ISDYNAMIC
    bne EL                      ; A dynamic array has no bounds

    ; The same index type and limits
    ldz #type::indextype
    jsr loadQPtr1
    stq ptr1
    ldz #type::indextype
    jsr loadQPtr2
    stq ptr2
    ldz #type::kind
    nop
    lda (ptr1),z
    nop
    cmp (ptr2),z
    bne NO
    ldz #type::min
    jsr isSameLimit
    bne NO
    ldz #type::max
    jsr isSameLimit
    bne NO

    ; The same element type
EL: jsr loadTypes
    ldz #type::subtype
    jsr loadQPtr2
    stq ptr2
    ldz #type::subtype
    jsr loadQPtr1
    jsr pushQ                   ; pushQ doesn't keep Q
    ldq ptr2
    jsr pushQ
    jsr isSameType
    bra DN

    ; An enumeration's values
EN: ldq ptr1
    jsr getEnumValues
    stq fields1
    ldq ptr2
    jsr getEnumValues
    bra CF

    ; A record's fields
RC: ldz #type1Offset
    jsr loadStackValue
    jsr getRecordFields
    stq fields1
    ldz #type2Offset
    jsr loadStackValue
    jsr getRecordFields

    ; Compares fields1 with Q
CF: stq ptr4
    ldx #3
:   lda fields1,x
    cmp ptr4,x
    bne NO
    dex
    bpl :-

YS: lda #0
    bra DN
NO: lda #1
DN: pha
    jsr popQ
    jsr popQ
    pla
    rts
.endproc

; This routine loads isSameType's two types into ptr1 and ptr2
.proc loadTypes
    ldz #type1Offset
    jsr loadStackValue
    stq ptr1
    ldz #type2Offset
    jsr loadStackValue
    stq ptr2
    rts
.endproc

; This routine replaces the type at offset Z on the runtime stack with its
; base type.
.proc rebaseOnStack
    phz
    jsr loadStackValue
    jsr getBaseType
    stq ptr3
    plz
    ldx #0
:   lda ptr3,x
    nop
    sta (stackPointer),z
    inz
    inx
    cpx #4
    bne :-
    rts
.endproc

; This routine returns with Z set if the subrange limit expressions at
; offset Z in the index types in ptr1 and ptr2 are the same: both
; missing, or the same kind and value.
.proc isSameLimit
    phz
    jsr loadQPtr1
    stq ptr3
    plz
    jsr loadQPtr2
    stq ptr4
    ldx #3
:   lda ptr3,x
    cmp ptr4,x
    bne L1
    dex
    bpl :-
    lda #0                      ; The same expression, or both missing
    rts

L1: ldq ptr3
    jsr isQZero
    beq NO
    ldq ptr4
    jsr isQZero
    beq NO
    ldz #expr::kind
    nop
    lda (ptr3),z
    nop
    cmp (ptr4),z
    bne DN
    ldz #expr::value
    ldx #4
:   nop
    lda (ptr3),z
    nop
    cmp (ptr4),z
    bne DN
    inz
    dex
    bne :-
DN: rts
NO: lda #1
    rts
.endproc

; This routine returns with the carry set if the type in Q holds a file:
; it is one, or a record field or an array element, or one of theirs, is.
; It calls itself for a field or an element, and keeps the field it is
; at on the runtime stack.
.proc typeHasFile
    jsr getBaseType
    stq ptr1
    ldz #type::kind
    nop
    lda (ptr1),z
    cmp #TYPE_FILE
    lbeq YS
    cmp #TYPE_TEXT
    lbeq YS
    cmp #TYPE_ARRAY
    bne RC
    ldz #type::subtype
    jsr loadQPtr1
    bra typeHasFile

RC: cmp #TYPE_RECORD
    bne NO
    ldq ptr1
    jsr getRecordFields
    jsr pushQ                   ; The field, kept across the calls
    ldz #0
    jsr loadStackValue

LP: jsr isQZero
    beq PN
    stq ptr1
    ; A field's type is its symbol's if it has one, as icodeRecordInit
    ; looks it up
    ldz #decl::node
    jsr loadQPtr1
    jsr isQZero
    beq DT
    stq ptr2
    ldz #symbol::type
    jsr loadQPtr2
    bra CK
DT: ldz #decl::type
    jsr loadQPtr1
CK: jsr typeHasFile
    bcs PY
    ldz #0
    jsr loadStackValue
    stq ptr1
    ldz #decl::next
    jsr loadQPtr1
    stq ptr3
    ldz #0
    ldx #0
:   lda ptr3,x
    nop
    sta (stackPointer),z
    inz
    inx
    cpx #4
    bne :-
    ldq ptr3
    bra LP

PY: jsr popQ
YS: sec
    rts
PN: jsr popQ
NO: clc
    rts
.endproc

; This routine returns the fields (a chain of decls) of the record type in
; Q, or zero. They are its base type's paramFields. An expression's type
; has them too: evalName, evalSubscript and evalPointer copy them.
.proc getRecordFields
    jsr getBaseType
    stq ptr1
    ldz #type::paramFields
    jmp loadQPtr1
.endproc

; This routine returns the values (paramFields) of the enumeration whose
; base type is in Q. They are in its subtype, as checkEnumerationParam
; finds them, or in the type itself if it has none (an anonymous one).
; It changes only ptr3.
.proc getEnumValues
    stq ptr3
    ldz #type::subtype
    jsr loadQPtr3
    jsr isQZero
    beq :+
    stq ptr3
:   ldz #type::paramFields
    jmp loadQPtr3
.endproc

; This routine returns with Z set if the path in the expression in Q
; starts at a name (a variable or a parameter): it is a name, or a field
; or an element of one, followed to its root through the lefts.
.proc pathHasRoot
L1: stq ptr1
    ldz #expr::kind
    nop
    lda (ptr1),z
    cmp #EXPR_FIELD
    beq L2
    cmp #EXPR_SUBSCRIPT
    bne DN
L2: ldz #expr::left
    jsr loadQPtr1
    bra L1
DN: cmp #EXPR_NAME
    rts
.endproc
