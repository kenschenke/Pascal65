;
; screen.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Jump table for the Screen library
; 
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT

; The first two entries are init and cleanup, then one per routine in the
; order of screen.pas. A change here changes __JMPTBLSIZE__ in screen.cfg.

.import initScreenLibrary, cleanupScreenLibrary
.import clearScreen, drawChar, drawCharRaw, drawText, drawTextRaw
.import getScreenSize, setScreenSize
.import setBackgroundColor, setBorderColor, setReverse, setTextColor
.import setLowerCase, setUpperCase
.import gotoXY, whereX, whereY, cursorOn, cursorOff
.import window, fullWindow, clrEol, insLine, delLine
.import getChar, getCharRaw, getColor
.import setAttributes, waitVBlank, waitRaster

.segment "JMPTBL"

jmp initScreenLibrary
jmp cleanupScreenLibrary
jmp clearScreen
jmp drawChar
jmp drawCharRaw
jmp drawText
jmp drawTextRaw
jmp getScreenSize
jmp setBackgroundColor
jmp setBorderColor
jmp setLowerCase
jmp setReverse
jmp setScreenSize
jmp setTextColor
jmp setUpperCase
jmp gotoXY
jmp whereX
jmp whereY
jmp cursorOn
jmp cursorOff
jmp window
jmp fullWindow
jmp clrEol
jmp insLine
jmp delLine
jmp getChar
jmp getCharRaw
jmp getColor
jmp setAttributes
jmp waitVBlank
jmp waitRaster
