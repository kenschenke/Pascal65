;
; charset.s
; Ken Schenke (kenschenke@gmail.com)
;
; The charset pointer and the ROM fonts for the Fonts library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; The charset in use is the VIC-IV's CHARPTR ($D068-$D06A), 24 bits. The
; KERNAL's font is the special value $001000 ($001800 for lower case), the
; VIC-IV's internal character memory (plans/screenlib.md, "Fonts"). Writing
; CHARPTR isn't hot, so nothing else needs setting again. Screen's
; SetLowerCase and SetUpperCase set or clear its bit 11, whatever charset
; is in use, and put back only that bit, so cleanup here puts back the
; whole pointer and the two agree in either order.

.include "runtime.inc"
.include "fonts.inc"

.p4510

.export initFonts, cleanupFonts
.export setCharset, getCharset, selectRomFont
.export readCharptr, charRoom, romFont, romMid, romHigh, addr, room

.bss

savedPtr: .res 3                ; CHARPTR as the program started
changed: .res 1                 ; Non-zero once the library set CHARPTR
romFont: .res 1                 ; The ROM font CopyRomCharset copies
addr: .res 4                    ; An address, for charRoom
room: .res 2                    ; charRoom's result

.rodata

; The ROM fonts' addresses (the low byte is 0), in ROMFONT_* order: A, the
; C64 set with ASCII lower case; B, a terminal style set; C, the C64's
; PETSCII set, whose glyphs are the KERNAL's
romMid: .byte $90, $d0, $d0
romHigh: .byte $02, $03, $02

; Where memory a font may be written to ends, by bank (the low byte is 0):
; bank 0 at $10000, where the DOS's buffers start; bank 1 at $1F700, the
; reserved page; banks 4 and 5 at $60000, the end of chip RAM. Banks 2 and
; 3 are the ROM, which charRoom refuses before it looks here.
limitMid: .byte $00, $f7, $00, $00, $00, $00
limitHigh: .byte $01, $01, $00, $00, $06, $06

.code

; The loader zeros the library's BSS, but a program run again from memory
; finds it as the last run left it.
.proc initFonts
    ldx #2
:   lda CHARPTR,x
    sta savedPtr,x
    dex
    bpl :-
    lda #0
    sta changed
    lda #ROMFONT_C
    sta romFont
    rts
.endproc

; Puts back the charset the program started with, if the library changed
; it, so a program ends, normally or with a runtime error, with the
; KERNAL's font.
.proc cleanupFonts
    lda changed
    beq DN
    ldx #2
:   lda savedPtr,x
    sta CHARPTR,x
    dex
    bpl :-
    lda #0
    sta changed
DN: rts
.endproc

; Procedure SetCharset(address : Cardinal)
;
; Shows the charset at address, any address the VIC-IV can fetch from.
.proc setCharset
    lda #0
    jsr rtLibLoadParam
    sta CHARPTR
    stx CHARPTR+1
    lda sreg
    sta CHARPTR+2
    lda #1
    sta changed
    ldz #0
    rts
.endproc

; Function GetCharset : Cardinal
.proc getCharset
    lda CHARPTR+2
    sta sreg
    lda #0
    sta sreg+1
    lda CHARPTR
    ldx CHARPTR+1
    ldz #0
    jmp rtLibReturnValue
.endproc

; Procedure SelectRomFont(font : Byte)
;
; Shows ROM font A, B or C (ROMFONT_*) in the case the screen shows (CHARPTR
; bit 11), and makes it the font CopyRomCharset copies. Any other number
; does nothing.
.proc selectRomFont
    lda #0
    jsr rtLibLoadParam
    cmp #ROMFONT_COUNT
    bcs DN
    tax
    stx romFont
    lda #0
    sta CHARPTR
    lda CHARPTR+1
    and #CASEBIT
    ora romMid,x
    sta CHARPTR+1
    lda romHigh,x
    sta CHARPTR+2
    lda #1
    sta changed
DN: ldz #0
    rts
.endproc

; Reads CHARPTR into addr
.proc readCharptr
    ldx #2
:   lda CHARPTR,x
    sta addr,x
    dex
    bpl :-
    lda #0
    sta addr+3
    rts
.endproc

; Gives in room the number of bytes, at most CHARSET_SIZE (4096), that may
; be written from addr: 0 if addr isn't RAM a font may be in (below $2000,
; where the KERNAL's font is, the ROM at $20000-$3FFFF or past chip RAM),
; and fewer where the free memory ends sooner (limitMid, limitHigh).
.proc charRoom
    lda #0
    sta room
    sta room+1
    lda addr+3
    bne DN                      ; Past chip RAM
    ldx addr+2
    cpx #$06
    bcs DN                      ; Past chip RAM
    cpx #$02
    beq DN                      ; The ROM
    cpx #$03
    beq DN
    cpx #$00
    bne :+
    lda addr+1
    cmp #$20
    bcc DN                      ; Below $2000
    ; The bytes from addr to the bank's limit, in 24 bits
:   sec
    lda #0
    sbc addr
    sta room
    lda limitMid,x
    sbc addr+1
    sta room+1
    lda limitHigh,x
    sbc addr+2
    bcc NO                      ; addr is past the limit
    bne FL                      ; 64K or more
    lda room+1
    cmp #>CHARSET_SIZE
    bcc DN                      ; Less than CHARSET_SIZE
FL: lda #<CHARSET_SIZE
    sta room
    lda #>CHARSET_SIZE
    sta room+1
    rts
NO: lda #0
    sta room
    sta room+1
DN: rts
.endproc
