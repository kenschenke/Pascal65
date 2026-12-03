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
;
; @ of an overlay routine (PRP with ICODE_CALL_OVERLAY, in genTrinary.s)
; is a routine pointer to a thunk the overlay manager makes: the code
; puts the overlay's number in sreg+1 and calls the linker symbol
; "ovlthunk" in place of pushEax. A routine that isn't an entry has a
; label without a period, and only its own unit can name it, so its
; overlay is the unit's own (modName).

.include "asmlib.inc"
.include "linker.inc"
.include "codegen.inc"

.export ovlTags, ovlNumTag, genOvlBytes, strOvlThunk

.import strbuf, genOneInstruction, modName

.data

strOvl: .asciiz ".ovl"
strOvlThunk: .asciiz "ovlthunk"

.bss

label: .res OBJ_NAME_MAX+1  ; "name.ovl", null-terminated

.code

; This routine adds the linker tags of an overlay call's inline bytes for
; the label in strbuf: the overlay's number Z bytes past codeOffset, and
; the address after it.
.proc ovlTags
    phz
    jsr ovlNumTag
    plz
    inz
    lda #<strbuf
    ldx #>strbuf
    ldy #LINKADDR_BOTH
    jmp linkAddressLookup
.endproc

; This routine adds a LINKADDR_LOW linker tag, Z bytes past codeOffset,
; for the number of the overlay that has the label in strbuf: "name.ovl"
; from "name.N", or the unit's own (modName) for a label without a
; period. strbuf is kept.
.proc ovlNumTag
    phz
    ldx #0
:   lda strbuf,x
    beq OW
    cmp #'.'
    beq SF
    sta label,x
    inx
    bra :-
OW: ldx #0
:   lda modName,x
    beq SF
    sta label,x
    inx
    bra :-
SF: ldy #0
:   lda strOvl,y
    sta label,x
    inx
    iny
    cmp #0
    bne :-

    plz
    lda #<label
    ldx #>label
    ldy #LINKADDR_LOW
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
