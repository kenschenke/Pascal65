;
; setcolor.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; With VIC-III attributes on ($D031 bit 5), which the KERNAL keeps on in
; every mode, a colour RAM byte's low nibble is the colour and its high
; nibble blink (bit 4), reverse (5), bold (6) and underline (7). Bold is
; the colour's fifth bit: colours 16-31 are 0-15 with bold, as the editor's
; ESC S stores them.

.include "runtime.inc"

.p4510

.export setBackgroundColor, setBorderColor, setTextColor, textColor
.export setAttributes, attrs

.bss

textColor: .res 1               ; The colour byte, bit 6 for bold. Init: 1.
attrs: .res 1                   ; SetAttributes' bits, in the high nibble

.code

.proc setBackgroundColor
    lda #0
    jsr rtLibLoadParam
    sta $d021
    rts
.endproc

.proc setBorderColor
    lda #0
    jsr rtLibLoadParam
    sta $d020
    rts
.endproc

; A colour over 31 is taken modulo 32
.proc setTextColor
    lda #0
    jsr rtLibLoadParam
    tax
    and #$0f
    sta textColor
    txa
    and #$10
    beq :+                      ; Branch if not 16-31
    lda #$40
    tsb textColor               ; Bold
:   rts
.endproc

; The attributes (AttrBlink to AttrUnderline in screen.pas, bits 0-3) the
; drawing routines add to the text colour. Init and cleanup clear them.
.proc setAttributes
    lda #0
    jsr rtLibLoadParam
    asl a
    asl a
    asl a
    asl a
    sta attrs
    rts
.endproc
