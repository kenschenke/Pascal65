;
; ovlCall.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Calls through the overlay manager (plans/overlays.md)
;
; Code outside an overlay unit reaches its routines (JSR with
; ICODE_CALL_OVERLAY, in genTrinary.s) and its init block (OIC, in
; genUnary.s) through the runtime's overlay manager, which loads the
; unit's overlay first. The JSR to the manager is followed by the
; overlay's number and the address. Only the linker numbers the overlays,
; so the number is a LINKADDR_LOW relocation against the import
; "name.ovl", which the linker defines as the overlay unit's number. The
; name comes from the label of the routine or init block, "name.N"
; (icodeExports.s in icodeasm): an overlay unit's entry.

.include "asmlib.inc"
.include "linker.inc"
.include "codegen.inc"

.export ovlTags, genOvlBytes

.import strbuf, genOneInstruction

.data

strOvl: .asciiz ".ovl"

.bss

label: .res OBJ_NAME_MAX+1  ; "name.ovl", null-terminated

.code

; This routine adds the linker tags of an overlay call's inline bytes for
; the label in strbuf: the overlay's number Z bytes past codeOffset, and
; the address after it.
.proc ovlTags
    phz

    ; "name.ovl" from "name.N"
    ldx #0
:   lda strbuf,x
    cmp #'.'
    beq :+
    sta label,x
    inx
    bra :-
:   ldy #0
:   lda strOvl,y
    sta label,x
    inx
    iny
    cmp #0
    bne :-

    plz
    phz
    lda #<label
    ldx #>label
    ldy #LINKADDR_LOW
    jsr linkAddressLookup
    plz
    inz
    lda #<strbuf
    ldx #>strbuf
    ldy #LINKADDR_BOTH
    jmp linkAddressLookup
.endproc

; This routine writes an overlay call's last three bytes, the overlay's
; number and the address, as zeros for the linker to fill in.
.proc genOvlBytes
    lda #0
    jsr genOneInstruction
    lda #0
    jsr genOneInstruction
    lda #0
    jmp genOneInstruction
.endproc
