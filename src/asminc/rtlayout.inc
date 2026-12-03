;;;
 ; rtlayout.inc
 ; Ken Schenke (kenschenke@gmail.com)
 ;
 ; The layout of a compiled program
 ;
 ; Copyright (c) 2026
 ; Use of this source code is governed by an MIT-style
 ; license that can be found in the LICENSE file or at
 ; https://opensource.org/licenses/MIT
;;;

; Include asm.inc first.

; The PRG loads here, at the start of BASIC, and the linker lays it out
; (genObjCode.s in linkerasm):
;
;    the BASIC line "10 BANK 0:SYS 8209", then JMP to the program header
;    20 bytes for the MEGA65's DMA command block
;    the runtime at RT_BASE: static, its jump table, core and packages;
;        dynamic, an empty jump table and the loader (loader.s)
;    the libraries, in the program's Uses order
;    the program module, which starts with the program header
;    the resident units, in the program's order
;    the runtime's BSS (the linker symbols in linker.inc)
;    with overlay units, the overlay table, its stub and, at the next page,
;        the overlay manager (below)
;
; A program with overlay units (plans/overlays.md) has an overlay window
; after the PRG's last byte, at the next page, as large as the largest
; overlay unit's code and BSS. The linker links every overlay unit at the
; window and writes them back to back, after a load address of $0000, to
; the PRG's name with ".ovl" in place of ".prg" (or added). The heap's
; bottom (heapbottom) is the window's end. The overlay manager reads the
; file into the cache at OVL_CACHE_BASE at the first switch, and copies an
; overlay from there to the window to switch to it.
LINK_CODE_BASE = $2001
LINK_STUB_SIZE = 39         ; the BASIC line, the JMP and the DMA block
.assert LINK_CODE_BASE + LINK_STUB_SIZE = RT_BASE, error, "RT_BASE moved"

; A dynamic program's loader follows its empty jump table
LOADER_ADDR = RT_BASE + RT_JMPTBL_SIZE

; The program image, its heap and its runtime stack share $2001 up to the
; ceiling: $C000 for a static program, rtLow for a dynamic one. The linker
; fails a program that would leave less than MIN_HEAP_SIZE bytes of heap
; (errCodeSegmentOverflow or errCodeSegmentOverflowDyn). The dynamic
; loader checks the same against the runtime it loads.
LINK_STATIC_CEILING = $C000
MIN_HEAP_SIZE = 256

; Offsets in the program header (prgHeader.s in codegen) that the dynamic
; loader reads and patches when the program runs. prgHeader.s asserts them.
PRG_HEADER_CODE_OFFSET_1 = 13   ; .word the page zero backup
PRG_HEADER_CODE_OFFSET_2 = 62   ; the heap's bottom, low byte
PRG_HEADER_CODE_OFFSET_3 = 64   ; and high byte
PRG_HEADER_STACKSIZE1_L = 47    ; the runtime stack's size
PRG_HEADER_STACKSIZE1_H = 49
PRG_HEADER_STACKSIZE2_L = 54    ; the heap's top
PRG_HEADER_STACKSIZE2_H = 58
PRG_HEADER_STACKTOP_H = 41      ; the stack's top, high byte

; The overlay cache, past Mega-IP's $50000-$515FF (src/lib/net), to the
; end of bank 5. The overlays must fit it (errOverlayCacheOverflow).
OVL_CACHE_BASE = $52000
OVL_CACHE_SIZE = $E000

; The overlay table, which the linker writes after the runtime's BSS and
; defines the linker symbol "ovltable" at. An overlay's number, from 1 in
; the program's unit order, is its unit's "name.ovl" (linker.inc).
OVLTAB_COUNT = 0            ; .byte the number of overlays
OVLTAB_WINDOW = 1           ; .word the window's address
OVLTAB_SIZE = 3             ; .word the cache bytes used: the file's length
                            ; after its load address
OVLTAB_NAME = 5             ; the file's name, null-filled
OVLTAB_NAME_LEN = 17
OVLTAB_ENTRIES = OVLTAB_NAME + OVLTAB_NAME_LEN
                            ; then for each overlay, from number 1:
OVLENT_OFFSET = 0           ; .word its offset in the cache
OVLENT_LENGTH = 2           ; .word its length
OVLENT_SIZE = 4

; After the entries, the stub the program header calls as its runtime's
; first call ("rtinit", which the linker defines here when there are
; overlays). It calls the runtime's first call as it would have been
; (RT_RUNTIMEERRORINIT or the dynamic loader), then the overlay manager's
; init with the table's address:
;    JSR rtinit
;    LDA #<ovltable
;    LDX #>ovltable
;    JMP the manager
OVL_STUB_SIZE = 10

; The overlay manager (ovlmgr.inc in linkerasm) follows at the next page,
; zeros between. Its init is its first byte. Its variables follow it in
; memory, outside the PRG, and the window is at the page after them. The
; linker assembles it at these two pages to find its relocations.
OVLMGR_ORG_A = $0100
OVLMGR_ORG_B = $0200

; A static runtime package's header, before its entries (rtpkg.inc)
PKG_HEADER_SIZE = 5
