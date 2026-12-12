;
; timing.s
; Ken Schenke (kenschenke@gmail.com)
;
; Waiting for the raster: WaitVBlank and WaitRaster
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; Lines are the VIC-II's, as $D012 and $D011 bit 7 give them: 0 to 311 on
; PAL, 0 to 262 on NTSC. The text area is lines 51 to 250 in each of the
; KERNAL's modes (80x50's rows are half as tall).
;
; A wait returns when the raster reaches its line, the next time it does:
; a wait begun on the line waits a frame. An interrupt (System's raster
; callback, say) can stop the CPU while the line passes, so the raster is
; sampled and the wait ends once it has gone from below the line to it or
; past it, or round to the next frame past it. A line past the frame's
; last is reached at the frame's end, so the wait doesn't hang.

.include "runtime.inc"

.p4510

.export waitVBlank, waitRaster

VICCTRL1 = $d011                ; Bit 7 is bit 8 of the raster line
RASTER = $d012
VBLANK_LINE = 251               ; The first line below the text area

.bss

target: .res 2                  ; The line to wait for
prev: .res 2                    ; The raster at the last sample
cur: .res 2                     ; The raster now

.code

; Waits for the raster to leave the text area, at the start of the bottom
; border
.proc waitVBlank
    lda #<VBLANK_LINE
    ldx #>VBLANK_LINE
    bra waitLine
.endproc

.proc waitRaster
    lda #0                      ; Get the first parameter (line)
    jsr rtLibLoadParam
    ; Fall through to waitLine
.endproc

; Waits for the raster to reach the line in A/X
.proc waitLine
    sta target
    stx target + 1
    jsr readRaster
LP: sta prev
    stx prev + 1
    jsr readRaster
    sta cur
    stx cur + 1
    ldy #0                      ; Bit 0: at or past the line
    cmp target                  ; Bit 1: round to the next frame
    txa
    sbc target + 1
    bcc :+
    iny                         ; The raster is at or past the line
:   lda cur
    cmp prev
    lda cur + 1
    sbc prev + 1
    bcs :+
    iny                         ; It is below the last sample: a new frame
    iny
:   lda prev
    cmp target
    lda prev + 1
    sbc target + 1
    bcs PP                      ; Branch if the last sample was at or past
    tya                         ; From below the line: at or past it, or
    bne DN                      ; round to the next frame
    beq NX
PP: cpy #3                      ; From past the line: round to the next
    beq DN                      ; frame and at or past it
NX: lda cur
    ldx cur + 1
    bra LP
DN: rts
.endproc

; Returns the raster line in A/X. The low byte is read on both sides of
; the high bit, so both are from one line.
.proc readRaster
:   lda RASTER
    ldx VICCTRL1
    cmp RASTER
    bne :-
    pha
    txa
    asl a                       ; Bit 8 to the carry
    lda #0
    rol a
    tax
    pla
    rts
.endproc
