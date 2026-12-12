;
; fonts.s
; Ken Schenke (kenschenke@gmail.com)
;
; Jump table for the Fonts library
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; The first two entries are init and cleanup, then one per routine in the
; order of fonts.pas. A change here changes __JMPTBLSIZE__ in fonts.cfg.

.import initFonts, cleanupFonts
.import setCharset, getCharset, copyRomCharset, defineChar, loadCharset
.import selectRomFont

.segment "JMPTBL"

jmp initFonts
jmp cleanupFonts
jmp setCharset
jmp getCharset
jmp copyRomCharset
jmp defineChar
jmp loadCharset
jmp selectRomFont
