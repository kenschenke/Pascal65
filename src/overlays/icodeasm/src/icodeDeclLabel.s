;
; icodeDeclLabel.s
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

.export declBlockLabel

.import formatArrayDeclLabel, icodeLabel

.code

; This routine formats in icodeLabel the label of the declaration block
; of the record or array the expression in Q names, from its access path:
;
;   a variable or parameter    its block's (formatArrayDeclLabel)
;   x.f                        x's label, "+" and f's offset in decimal
;   x[i]                       x's label and "+1" (each dimension is one)
;
; icodeRecordInit and icodeArrayInit name a field's and an element's
; blocks the same way, so the label depends only on the path, not on i.
; A path that starts anywhere else (p^) has no block: the carry is set.
.proc declBlockLabel
    stq ptr1
    ldz #expr::kind
    nop
    lda (ptr1),z
    cmp #EXPR_NAME
    beq NM
    cmp #EXPR_FIELD
    beq FS
    cmp #EXPR_SUBSCRIPT
    beq FS
    sec
    rts

NM: ldz #expr::node
    neg
    neg
    nop
    lda (ptr1),z
    jsr formatArrayDeclLabel
    clc
    rts

    ; A field or a subscript: the left's label first
FS: pha                     ; the kind
    ldz #expr::right
    neg
    neg
    nop
    lda (ptr1),z
    jsr pushQ               ; the field's name
    ldz #expr::left
    neg
    neg
    nop
    lda (ptr1),z
    jsr declBlockLabel
    php
    jsr popQ
    stq ptr2
    plp
    pla
    bcs DN
    ldx #1                  ; an element: "+1"
    stx intOp1
    ldx #0
    stx intOp1+1
    cmp #EXPR_SUBSCRIPT
    beq AP
    ldz #expr::node         ; a field: its offset
    neg
    neg
    nop
    lda (ptr2),z
    stq ptr2
    ldz #symbol::offset
    nop
    lda (ptr2),z
    sta intOp1
    inz
    nop
    lda (ptr2),z
    sta intOp1+1

AP: ldx #0                  ; the end of the label
:   lda icodeLabel,x
    beq :+
    inx
    bne :-
:   lda #'+'
    sta icodeLabel,x
    inx
    txa
    clc
    adc #<icodeLabel
    pha
    lda #0
    adc #>icodeLabel
    tax
    pla
    jsr writeInt16
    clc
DN: rts
.endproc
