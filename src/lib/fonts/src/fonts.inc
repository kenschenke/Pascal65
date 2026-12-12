;
; fonts.inc
; Ken Schenke (kenschenke@gmail.com)
;
; Definitions shared by the Fonts library's files
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

CHARPTR = $d068                 ; The VIC-IV's charset pointer, 24 bits
CASEBIT = $08                   ; CHARPTR bit 11, in $D069: lower case

; The ROM fonts (RomFontA to RomFontC in fonts.pas)
ROMFONT_A = 0
ROMFONT_B = 1
ROMFONT_C = 2
ROMFONT_COUNT = 3

CHARSET_SIZE = 4096             ; 512 characters of 8 bytes
CHAR_SIZE = 8                   ; A character's bytes
MAX_CODE_HI = 2                 ; A code's high byte must be below this

ARRAY_HEADER = 6                ; A static array's header, before its data
