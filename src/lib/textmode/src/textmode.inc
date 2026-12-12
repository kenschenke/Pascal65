;
; textmode.inc
; Ken Schenke (kenschenke@gmail.com)
;
; Definitions shared by the TextMode library's files
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; The VIC-IV's registers (plans/screenlib.md, "Hardware facts")
VICCTRL3 = $d031                ; Hot: H640 (bit 7) and V400 (bit 3)
H640 = $80
V400 = $08
TEXTXPOS = $d04c                ; 12 bits; $D04D bits 4-7 are SPRTILEN
TEXTYPOS = $d04e                ; 12 bits; $D04F bits 4-7 are SPRTILEN
LINESTEP = $d058                ; Bytes per row, 16 bits
CHRXSCL = $d05a                 ; 120ths of a character pixel per pixel
CHRYSCL = $d05b                 ; Physical rasters per character pixel, less 1
CHRCOUNT = $d05e                ; Characters per row, bits 0-7
SCRNPTR = $d060                 ; Screen RAM, 28 bits
SCRNPTRMB = $d063               ; Bits 0-3 SCRNPTR's, 4-5 CHRCOUNT's, 6-7 others
COLPTR = $d064                  ; Colour RAM offset, 16 bits
CHARPTR = $d068                 ; Charset, 24 bits: reset by a hot write
DISPROWS = $d07b                ; Rows less one
MULTINA = $d770
MULTINB = $d774
MULTOUT = $d778

; The KERNAL editor's variables
WINBOTTOM = $e4                 ; The window, absolute, 0-based and inclusive
WINTOP = $e5
WINLEFT = $e6
WINRIGHT = $e7
CURROW = $eb                    ; The cursor
CURCOL = $ec
EDCOLOR = $f1                   ; The colour CHROUT writes and $93 clears in

; Sizes SetTextSize takes
MAX_COLS = 170                  ; CHRXSCL is 1.5 times the columns, at most 255
MAX_ROWS = 50                   ; V400's rows in the 400 lines of the display
V400_ROWS = 25                  ; More rows than this need V400
MAX_CELLS = 6144                ; A page's memory (plans/screenlib.md, "Memory")
FIT_COLS = 80                   ; The columns CHRXSCL 120 shows (H640)

; The pages (plans/screenlib.md, "Memory"). Page 0 is the screen the
; program started with until SetTextSize, then PAGE0_SCR; page 1 shares
; Graphics' $12000 block (LS_OWNER12000 in libshared.inc).
PAGE0_SCR = $40800
PAGE0_COL = $4000               ; Colour RAM offset, $FF84000
PAGE1_SCR = $12000
PAGE1_COL = $2000               ; Colour RAM offset, $FF82000
COLRAM_MB = $ff                 ; Colour RAM is at $FF80000
COLRAM_BANK = $08
