;
; libshared.inc
; Ken Schenke (kenschenke@gmail.com)
;
; The shared library area: state libraries share, since a library can't
; call another (plans/graphicslib.md, "Shared library area", and
; docs/docs/libraries/shared.md). It is an ABI: fields are only ever
; added at the end of a section.
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; The area is in bank 0, below the Net library's trampoline and above the
; chain loader and its filename ($1600, prgChain.s), which are written
; during the libraries' cleanup.
LIBSHARED = $1d00
LIBSHARED_SIZE = $100
NET_TRAMP = $1e00               ; The Net library's trampoline (tramp.s)
.assert LIBSHARED + LIBSHARED_SIZE <= NET_TRAMP, error, "LIBSHARED overlaps"

; The header. A library that finds no signature writes the header, with no
; owner. Memory at power-on is random on real hardware, so a reader trusts
; a field only as its section says.
LS_SIG = LIBSHARED              ; 'L', 'S': the header is valid
LS_VERSION = LIBSHARED + 2      ; LS_VERSION_CUR
LS_OWNER12000 = LIBSHARED + 3   ; Who has the $12000 block: LS_OWNER_*
LS_SIG1 = $4c                   ; ASCII 'L' (a character constant
LS_SIG2 = $53                   ; would go through the target's charmap)
LS_VERSION_CUR = 1
LS_OWNER_NONE = 0
LS_OWNER_GRAPHICS = 1
LS_OWNER_TEXTMODE = 2

; $1D10: Graphics' section (32 bytes) and $1D30: the drawing state (32
; bytes), in plans/graphicslib.md.

; $1D50: TextMode's section (16 bytes): the draw page. While LS_TM_FLAGS
; has LS_TM_DRAWPAGE, Screen and ScreenBlocks draw and read at the screen
; and colour RAM given here, not at those the VIC-IV shows. TextMode is
; the only writer. Every library that reads the section clears
; LS_TM_FLAGS in its init, so a flag a crash left (cleanup skipped) is
; never trusted. The flag is cleared again at TextMode's cleanup.
LS_TM_FLAGS = LIBSHARED + $50
LS_TM_DRAWPAGE = $01            ; The addresses below are the draw page's
LS_TM_PAGE = LIBSHARED + $51    ; The draw page's number
LS_TM_SCR = LIBSHARED + $52     ; Its screen RAM, 28 bits in 4 bytes
LS_TM_COL = LIBSHARED + $56     ; Its colour RAM offset (as COLPTR), 2 bytes

; $1D60-$1DFF: free for future libraries (sections of 16 or 32)
