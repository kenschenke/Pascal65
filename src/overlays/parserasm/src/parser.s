;
; parser.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Parser entry point, initialization and shared parser state

.include "4510macros.inc"
.include "zeropage.inc"
.include "asmlib.inc"
.include "asm.inc"
.include "linelen.inc"

.export handleParse, parserError, setUnitsList, getUnitsList, units
.export parserIcode, parserToken, currentLineNumber, parserString, parserValue, parserType
.export parserModuleType, runtimeStackSize, isInUnitInterface, getRuntimeStackSize
.export runtimeMode, runtimeModeSeen, getRuntimeMode
.export lastParserString, saveParserString, calcNamePtr, parserInit
.export registerExpectWarnHandler, registerExpectErrorHandler
.export expectWarnHandler, expectErrorHandler

.import getToken, parseModule

.bss

parserIcode: .res 4
parserToken: .res 1
currentLineNumber: .res 2
parserString: .res MAX_LINE_LENGTH+1     ; a token: at most a line and a zero
lastParserString: .res MAX_LINE_LENGTH+1
parserValue: .res 4
parserType: .res 1
runtimeStackSize: .res 2
runtimeMode: .res 1         ; RT_MODE_* (asm.inc)
runtimeModeSeen: .res 1     ; non-zero after $StaticRuntime or $DynamicRuntime
parserModuleType: .res 1
isInUnitInterface: .res 1
units: .res 4
expectWarnHandler: .res 2
expectErrorHandler: .res 2

.code

.proc parserInit
    lda #0
    sta expectWarnHandler
    sta expectWarnHandler+1
    sta expectErrorHandler
    sta expectErrorHandler+1
    rts
.endproc

.proc handleParse
    stq parserIcode

    stq ptr1
    lda #0
    ldx #0
    jsr setMemBufPos

    ; No string read yet: a module with no name (errMissingIdentifier)
    ; names its declaration with parserString, which another overlay
    ; loaded over this one's BSS left
    lda #0
    sta parserString

    ; Default of 512 bytes
    sta runtimeStackSize
    lda #2
    sta runtimeStackSize+1

    ; The runtime is loaded dynamically by default
    lda #RT_MODE_DYNAMIC
    sta runtimeMode
    lda #0
    sta runtimeModeSeen

    jsr getToken
    jmp parseModule
.endproc

.proc parserError
    ldx currentLineNumber
    ldy currentLineNumber+1
    jmp compilerError
.endproc

.proc setUnitsList
    stq units
    rts
.endproc

.proc getUnitsList
    ldq units
    rts
.endproc

.proc getRuntimeStackSize
    lda runtimeStackSize
    ldx runtimeStackSize+1
    rts
.endproc

; This routine returns the runtime mode (RT_MODE_* in asm.inc) in A, from
; the $StaticRuntime or $DynamicRuntime directive of the last module
; parsed. The compiler reads it after parsing the program.
.proc getRuntimeMode
    lda runtimeMode
    rts
.endproc

.proc registerExpectWarnHandler
    sta expectWarnHandler
    stx expectWarnHandler+1
    rts
.endproc

.proc registerExpectErrorHandler
    sta expectErrorHandler
    stx expectErrorHandler+1
    rts
.endproc

; Copy parserString to lastParserString
.proc saveParserString
    ldx #0
:   lda parserString,x
    sta lastParserString,x
    inx
    cpx #MAX_LINE_LENGTH+1
    bne :-
    rts
.endproc

; Structure pointer in A/X/Y and structure offset in Z.
; Address returned in Q.
.proc calcNamePtr
    stz intOp32
    ldz #0
    stz intOp32+1
    stz intOp32+2
    stz intOp32+3
    clc
    adcq intOp32
    rts
.endproc
