;
; blocks.inc
; Ken Schenke (kenschenke@gmail.com)
;
; Definitions shared by the ScreenBlocks library's files
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; DMA commands (dmaRun)
DMA_COPY = $00
DMA_FILL = $03

; ScrollRect's directions (screenblocks.pas)
SCROLL_UP = 0
SCROLL_DOWN = 1
SCROLL_LEFT = 2
SCROLL_RIGHT = 3

; The screen code ScrollRect clears with
SC_SPACE = $20

; A saved rectangle's heap block: its column and row (0-based) and size,
; then each row's screen codes and colours
SAVED_COL = 0
SAVED_ROW = 1
SAVED_WIDTH = 2
SAVED_HEIGHT = 3
SAVED_CELLS = 4

; Calls the row routine whose address is at addr (a .addr in RODATA, since
; a v2 library can't take an address's bytes as immediates) for each row
; of the clipped rectangle (eachRow in rect.s)
.macro forRows addr
    lda addr
    ldx addr + 1
    jsr eachRow
.endmacro
