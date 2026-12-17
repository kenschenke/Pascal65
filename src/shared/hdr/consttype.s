;
; consttype.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; getConstType routine. Every constant of one kind shares one type
; (plans/compilermem.md phase 4). The parser gives a constant it (in place
; of a type of its own) and the header loader (hdrload.s) puts it in place
; of a constant's type record. The types are in the block
; initCompilerErrors allocates, after the messages, so they last as long
; as it does: they are never freed, and freeDecl leaves a DECL_CONST's
; type alone.
;
; A shared type never changes. It has its kind, TYPE_FLAG_ISCONST and the
; size the resolver gives the kind (getTypeSize), which resolveDeclaration
; writes into a declaration's type, so the resolver writes the same size
; again. Its size is in the .hdr and TPU interface records, so it must not
; depend on what was compiled before.

.include "ast.inc"
.include "asmlib.inc"
.include "error.inc"
.include "zeropage.inc"
.include "4510macros.inc"

.export getConstType

.assert CONST_TYPE_SLOTS * (MAX_ERROR_LENGTH + 1) >= CONST_TYPE_COUNT * .sizeof(type), error, "CONST_TYPE_SLOTS is too small"
.assert .sizeof(type) = 35, error, "CONST_TYPE_SLOTS in error.inc assumes a 35-byte type"

.rodata

; The kinds of type a constant can have (parseConstant), and their sizes
kinds:
    .byte TYPE_BYTE, TYPE_SHORTINT, TYPE_WORD, TYPE_INTEGER, TYPE_CARDINAL
    .byte TYPE_LONGINT, TYPE_REAL, TYPE_BOOLEAN, TYPE_CHARACTER
    .byte TYPE_STRING_VAR, TYPE_ADDRESS
sizes:
    .byte 1, 1, 2, 2, 4, 4, 4, 1, 1, 2, 0
sizesEnd:

.assert sizes - kinds = CONST_TYPE_COUNT, error, "CONST_TYPE_COUNT is wrong"
.assert sizesEnd - sizes = CONST_TYPE_COUNT, error, "a size is missing"

.code

; This routine gives the shared type of a constant whose TYPE_* kind is
; in A. It returns with the carry set and the type's address in Q (and
; ptr4), or with the carry clear if no constant has that kind.
; Destroys ptr4.
.proc getConstType
    ldx #CONST_TYPE_COUNT-1
:   cmp kinds,x
    beq Found
    dex
    bpl :-
    clc
    rts

    ; ptr4 is the block, plus CONST_TYPES_OFFSET, plus X types
Found:
    lda #<CONST_TYPES_OFFSET
    sta ptr4
    lda #>CONST_TYPES_OFFSET
    sta ptr4+1
    txa
    tay
    beq L2
L1: clc
    lda ptr4
    adc #.sizeof(type)
    sta ptr4
    bcc :+
    inc ptr4+1
:   dey
    bne L1
L2: clc
    lda ptr4
    adc parserErrors
    sta ptr4
    lda ptr4+1
    adc parserErrors+1
    sta ptr4+1
    lda parserErrors+2
    adc #0
    sta ptr4+2
    lda parserErrors+3
    adc #0
    sta ptr4+3

    ; heapAlloc zeroed the block, so the other fields are zero
    ldz #type::kind
    lda kinds,x
    nop
    sta (ptr4),z
    ldz #type::flags
    lda #TYPE_FLAG_ISCONST
    nop
    sta (ptr4),z
    ldz #type::size
    lda sizes,x
    nop
    sta (ptr4),z

    ldq ptr4
    sec
    rts
.endproc
