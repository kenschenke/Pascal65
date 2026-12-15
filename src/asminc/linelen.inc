;
; linelen.inc
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The longest source line, in characters, not counting its CR. The
; tokenizer's line buffer and token string, the parser's strings and code
; generation's literal buffer are sized from it. editor.inc, tokenizer.inc
; and buffer.inc include it, and a file can include more than one of them.

.ifndef LINELEN_INC
LINELEN_INC = 1

MAX_LINE_LENGTH = 120

.endif
