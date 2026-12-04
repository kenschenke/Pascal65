;
; decl.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Initialize, clone, and free array and record declarations.

; The runtime code manages array and record declarations using an information
; block.
;
; Array Declarations
;
; +----------------------------------------------------+
; | Bytes | Description                                |
; +-------|--------------------------------------------+
; | 2     | Heap offset - # of bytes past heap pointer |
; | 2     | Low index of array (signed 16-bit integer) |
; | 2     | High index of array                        |
; | 2     | Element size (signed 16-bit integer)       |
; | 2     | Pointer to literals                        |
; | 2     | Number of literals supplied                |
; | 2     | Pointer to element declaration block       |
; | 1     | Element type (see list below)              |
; +-------+--------------------------------------------+
;
; Element Types
;
; +-----------------------+
; | Number | Description  |
; +--------+--------------+
; | 1      | Real numbers |
; | 2      | Record       |
; | 3      | String       |
; | 4      | File handle  |
; | 5      | Array        |
; +--------+--------------+
;
; Array Literals
;
; If literals are part of the array initialization, they are stored in a block
; of memory and pointed at by the array declaration block. Scalar values are
; stored sequentially in memory. Real numbers are stored sequentially as
; null-terminated strings. String literals are stored the same way.
;
; Record Declarations
;
; Record declarations start with a 2-byte record size followed by a list of:
;
; +--------------------------------------------------------+
; | Bytes | Description                                    |
; +-------|------------------------------------------------+
; | 2     | Heap offset - # of bytes past heap pointer     |
; | 2     | Record size                                    |
; +--------------------------------------------------------+
; |  ******* Following list repeated as necessary *******  |
; +--------------------------------------------------------+
; | 1     | Element type from above (0 = end of list)      |
; | 2     | Pointer to declaration block (record or array) |
; | 2     | Offset - # of bytes from start of record       |
; +-------+------------------------------------------------+

.include "runtime.inc"

.export initDecl, freeDecl, cloneDecl, assignDecl

.import heapAlloc, heapFree, pusheax, popeax
.import initArrayDeclaration, initRecordDeclaration
.import freeArrayDeclaration, freeRecordDeclaration
.import cloneArrayDeclaration, cloneRecordDeclaration
.import getArrayHeapSize, getRecordSize
.import heapAddr, declAddr, declType    ; irqcall.s
.import asgDecl, asgKind, asgTarget, asgSource

ASSIGN_DYNAMIC = $80                ; In assignDecl's kind: a dynamic array

.code

.proc initDecl
    cpy #5                          ; Is this an array?
    bne :+                          ; Branch if not
    jmp initArrayDeclaration
:   jmp initRecordDeclaration
.endproc

.proc freeDecl
    ; The declaration block address at the top of the runtime stack
    ; needs to be preserved so it can be freed later.
    sta tmp1                        ; Save the declaration block address
    stx tmp2                        ; in tmp/tmp2
    sty tmp3                        ; Save declaration type in tmp3
    jsr popeax                      ; Pop the heap address off the stack
    sta heapAddr                    ; Store in heapAddr
    stx heapAddr+1
    jsr pusheax                     ; Push the heap address back onto the stack
    lda tmp1                        ; Load the declaration block address back into A/X
    ldx tmp2
    ldy tmp3                        ; Load the declaration type back into Y
    cpy #5                          ; Is this an array?
    bne :+                          ; Branch if not
    jsr freeArrayDeclaration
    jmp DN
:   jsr freeRecordDeclaration
DN: lda heapAddr
    ldx heapAddr+1
    jmp heapFree
.endproc

.proc cloneDecl
    sty declType                    ; Store the declaration type in declType for later
    sta declAddr                    ; Store the declaration block addr in declAddr
    stx declAddr+1
    cpy #5                          ; Are we cloning an array
    bne :+                          ; Branch if not
    ; The size comes from the source array's header, not the declaration
    ; block, because a dynamic array's length changes at runtime.
    ldy #1                          ; Source address at the top of the stack
    lda (sp),y
    tax
    dey
    lda (sp),y
    jsr getArrayHeapSize            ; Calculate the size of the array
    jmp L1                          ; Skip to L1
:   jsr getRecordSize               ; Get the size of the record
L1: jsr heapAlloc                   ; Allocate some memory for the cloned array or record
    sta heapAddr                    ; Store the target address in heapAddr
    stx heapAddr+1
    jsr popeax                      ; Pop the source address off the stack
    sta ptr1                        ; Store it in ptr1 for a bit
    stx ptr1+1
    lda heapAddr                    ; Load the target address into A/X
    ldx heapAddr+1
    jsr pusheax                     ; Push it onto the stack
    lda ptr1                        ; Load the source address into A/X
    ldx ptr1+1
    jsr pusheax                     ; Push that onto the stack as well
    lda declAddr                    ; Load the declaration block addr back into declAddr
    ldx declAddr+1
    ldy declType                    ; Load the declaration type into Y
    cpy #5                          ; Is this an array?
    bne :+                          ; Branch if not
    jsr cloneArrayDeclaration
    jmp ZZ
:   jsr cloneRecordDeclaration
ZZ: lda heapAddr                    ; Put the target address back on the stack
    ldx heapAddr+1
    jmp pusheax
.endproc

; This routine assigns a whole record or array (a := b): the target gets
; a copy of the source, which shares nothing with it.
; Inputs:
;   A/X - the declaration block
;   Y - the kind: 2 a record or 5 an array, plus ASSIGN_DYNAMIC for a
;       dynamic array
;   runtime stack (top) - the target: a record's or static array's
;       address, or a dynamic array's slot
;   runtime stack (under the target) - the source's address
; A record or static array is copied in place: what the target owns is
; freed, then the source is cloned into it. They have the same type, so
; the same size. A dynamic array's length can differ, so its block is
; freed, the source is cloned into a new block and the new block's address
; is stored in the slot, as setArrayLength does. Assigning a value to
; itself does nothing (it would free what it then copies from).
.proc assignDecl
    sta asgDecl
    stx asgDecl+1
    sty asgKind
    jsr popeax                      ; Pop the target
    sta asgTarget
    stx asgTarget+1
    jsr popeax                      ; Pop the source
    sta asgSource
    stx asgSource+1
    bit asgKind
    bmi DY                          ; Branch if a dynamic array
    lda asgTarget
    ldx asgTarget+1
    jsr isSource
    beq DN                          ; Branch if assigned to itself
    ; Push the target and the source for the clone, then the target
    ; again for the free
    jsr pusheax                     ; Keeps A/X
    lda asgSource
    ldx asgSource+1
    jsr pusheax
    lda asgTarget
    ldx asgTarget+1
    jsr pusheax
    jsr loadDecl
    cpy #5                          ; Is this an array?
    bne :+                          ; Branch if not
    jsr freeArrayDeclaration
    jsr loadDecl
    jmp cloneArrayDeclaration
:   jsr freeRecordDeclaration
    jsr loadDecl
    jmp cloneRecordDeclaration

    ; A dynamic array. Load its block from the slot.
DY: lda asgTarget
    sta ptr1
    lda asgTarget+1
    sta ptr1+1
    ldy #1
    lda (ptr1),y
    tax
    dey
    lda (ptr1),y
    jsr isSource
    beq DN                          ; Branch if assigned to itself
    jsr pusheax                     ; Free the old block
    jsr loadDecl
    jsr freeDecl
    lda asgSource                   ; Clone the source into a new block
    ldx asgSource+1
    jsr pusheax
    jsr loadDecl
    jsr cloneDecl                   ; Leaves the new block on the stack
    jsr popeax
    ldy asgTarget                   ; Store it in the slot
    sty ptr1
    ldy asgTarget+1
    sty ptr1+1
    ldy #0
    sta (ptr1),y
    iny
    txa
    sta (ptr1),y
DN: rts
.endproc

; Sets Z if A/X is asgSource. Keeps A/X.
.proc isSource
    cmp asgSource
    bne :+
    cpx asgSource+1
:   rts
.endproc

; Loads A/X with asgDecl and Y with asgKind, without ASSIGN_DYNAMIC
.proc loadDecl
    lda asgKind
    and #<~ASSIGN_DYNAMIC
    tay
    lda asgDecl
    ldx asgDecl+1
    rts
.endproc
