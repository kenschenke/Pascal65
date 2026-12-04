;
; main.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Tests the runtime's declaration block routines (decl.s, record.s and
; array.s in src/lib/runtime): assignDecl, which assigns a whole record or
; array, and the free and clone routines it calls.
;
; Each test is a script (tests.s, in the language of decl.inc). It builds
; records and arrays in the heap as the compiled program lays them out,
; with the declaration blocks icode writes for them, calls assignDecl and
; checks every field of the target, that it has its own copy of each
; string, that changing the source afterwards leaves it alone, and that
; once both are freed the heap is empty: the target's old strings were
; freed and nothing else leaked.
;
; The heap is at TESTMEM, and the runtime stack below TESTMEM_END. Both
; are set up fresh for each test.
;
; The scripts use three zero page pointers the runtime code under test
; doesn't: intPtr, stackP and savedStackPtr.

.include "rtt.inc"
.include "decl.inc"

.export suiteMain

.import heapInit, heapAlloc, assignDecl, freeDecl, pusheax
.import tests
.import rttTest, rttStep, rttExpect, rttActual, rttFail, rttCheck8
.import rttCheck16

; The runtime's zero page (runtime.inc, which can't be included here:
; under --cpu 4510, sp is a register)
rtsp = $04
ptr1 = $08

SCRIPT = $1c                ; intPtr: the script's next byte
PLACE = $1e                 ; stackP: the place a step names
STRP = $20                  ; savedStackPtr: a string

HEAP_BOTTOM = TESTMEM
HEAP_TOP = $87fc            ; The MAT's first entry
STACK_TOP = TESTMEM_END     ; The runtime stack grows down from here

.bss

vars: .res NUM_VARS * 2
vidx: .res 1
count: .res 2
declArg: .res 2
kindArg: .res 1
srcAddr: .res 2
tgtAddr: .res 2
kept: .res 2
strLen: .res 1

.data

opTable:
    .addr opNew, opWord, opStr, opHdr, opAssign, opChkW, opChkB, opChkS
    .addr opDiff, opSetC, opFree, opKeep, opKept, opEmpty, opDiffV
.assert (* - opTable) / 2 = NUM_OPS, error, "opTable"

strBadOp: .asciiz "bad opcode"
strBadVar: .asciiz "bad variable"
strStack: .asciiz "runtime stack pointer"
strWord: .asciiz "word"
strByte: .asciiz "byte"
strString: .asciiz "string differs"
strShared: .asciiz "target shares the source's block"
strKept: .asciiz "variable's block"
strNotEmpty: .asciiz "heap not empty"
strDynOff: .asciiz "a dynamic array's target is its slot"

.code

; Runs every test in the table in tests.s, which ends with 0, or
; FIRST_TEST to LAST_TEST (make test TESTSEL="-D FIRST_TEST=n ...")
.ifndef FIRST_TEST
FIRST_TEST = 1
.endif
.ifndef LAST_TEST
LAST_TEST = 255
.endif

.proc suiteMain
    lda #FIRST_TEST-1
    sta rttTest
L1: lda rttTest
    cmp #LAST_TEST
    bne :+
    rts
:   inc rttTest
    lda rttTest
    asl a
    tax
    lda tests-2,x
    sta SCRIPT
    lda tests-1,x
    sta SCRIPT+1
    ora SCRIPT
    bne :+
    rts
:   lda #0
    sta rttStep
    jsr setup
    jsr runScript
    bra L1
.endproc

; A fresh heap, runtime stack and variables
.proc setup
    lda #<HEAP_TOP
    sta ptr1
    lda #>HEAP_TOP
    sta ptr1+1
    lda #<HEAP_BOTTOM
    ldx #>HEAP_BOTTOM
    jsr heapInit
    lda #<STACK_TOP
    sta rtsp
    lda #>STACK_TOP
    sta rtsp+1
    ldx #NUM_VARS*2-1
    lda #0
:   sta vars,x
    dex
    bpl :-
    rts
.endproc

.proc runScript
L1: inc rttStep
    jsr fetch
    cmp #OP_END
    beq DN
    cmp #NUM_OPS+1
    bcc :+
    LDAX strBadOp
    jmp rttFail
:   asl a
    tax
    jsr dispatch
    bra L1
DN: rts

dispatch:
    jmp (opTable-2,x)
.endproc

; Returns the script's next byte in A. Keeps X.
.proc fetch
    ldy #0
    lda (SCRIPT),y
    inc SCRIPT
    bne :+
    inc SCRIPT+1
:   rts
.endproc

; Returns the script's next word in A/X
.proc fetchWord
    jsr fetch
    pha
    jsr fetch
    tax
    pla
    rts
.endproc

; Fetches a variable's number and returns it times two in X
.proc fetchVar
    jsr fetch
    cmp #NUM_VARS
    bcc :+
    LDAX strBadVar
    jmp rttFail
:   asl a
    tax
    rts
.endproc

; Fetches a variable and an offset and points PLACE at that place
.proc fetchPlace
    jsr fetchVar
    stx vidx
    jsr fetchWord
    ldy vidx
    clc
    adc vars,y
    sta PLACE
    txa
    adc vars+1,y
    sta PLACE+1
    rts
.endproc

; Loads A/X with the word at PLACE
.proc loadPlace
    ldy #1
    lda (PLACE),y
    tax
    dey
    lda (PLACE),y
    rts
.endproc

; Fails the step if the runtime stack pointer isn't STACK_TOP
.proc checkStack
    lda #<STACK_TOP
    sta rttExpect
    lda #>STACK_TOP
    sta rttExpect+1
    lda rtsp
    sta rttActual
    lda rtsp+1
    sta rttActual+1
    LDAX strStack
    jmp rttCheck16
.endproc

; NEW var, size
.proc opNew
    jsr fetchVar
    stx vidx
    jsr fetchWord
    sta count
    stx count+1
    jsr heapAlloc
    ldy vidx
    sta vars,y
    sta PLACE
    txa
    sta vars+1,y
    sta PLACE+1
    ; Fill it with zeros
    ldy #0
L1: lda count
    ora count+1
    beq DN
    tya
    sta (PLACE),y
    inc PLACE
    bne :+
    inc PLACE+1
:   lda count
    bne :+
    dec count+1
:   dec count
    bra L1
DN: rts
.endproc

; WORD var, off, value
.proc opWord
    jsr fetchPlace
    jsr fetchWord
    ldy #0
    sta (PLACE),y
    iny
    txa
    sta (PLACE),y
    rts
.endproc

; STR var, off, text
.proc opStr
    jsr fetchPlace
    ldy #0
:   lda (SCRIPT),y
    beq :+
    iny
    bne :-
:   sty strLen
    tya
    clc
    adc #1
    ldx #0
    jsr heapAlloc
    sta STRP
    stx STRP+1
    ldy #0
    lda strLen
    sta (STRP),y
:   cpy strLen
    beq :+
    lda (SCRIPT),y
    iny
    sta (STRP),y
    bra :-
:   ldy #0
    lda STRP
    sta (PLACE),y
    iny
    lda STRP+1
    sta (PLACE),y
    ; Move past the text and its zero
    jmp skipText
.endproc

; Moves SCRIPT past the text (strLen bytes) and its zero
.proc skipText
    lda SCRIPT
    sec
    adc strLen
    sta SCRIPT
    bcc :+
    inc SCRIPT+1
:   rts
.endproc

; HDR var, off, low, high, elemsize
.proc opHdr
    jsr fetchPlace
    ldy #0
:   phy
    jsr fetch
    ply
    sta (PLACE),y
    iny
    cpy #6
    bne :-
    rts
.endproc

; ASSIGN decl, kind, srcvar, srcoff, tgtvar, tgtoff
.proc opAssign
    jsr fetchWord
    sta declArg
    stx declArg+1
    jsr fetch
    sta kindArg
    jsr fetchPlace
    lda PLACE
    sta srcAddr
    lda PLACE+1
    sta srcAddr+1
    bit kindArg
    bmi DY
    jsr fetchPlace
    lda PLACE
    sta tgtAddr
    lda PLACE+1
    sta tgtAddr+1
    bra CL
    ; A dynamic array's target is the variable itself, its slot
DY: jsr fetchVar
    txa
    clc
    adc #<vars
    sta tgtAddr
    lda #0
    adc #>vars
    sta tgtAddr+1
    jsr fetchWord
    stx count
    ora count
    beq CL
    LDAX strDynOff
    jmp rttFail
CL: lda srcAddr
    ldx srcAddr+1
    jsr pusheax
    lda tgtAddr
    ldx tgtAddr+1
    jsr pusheax
    lda declArg
    ldx declArg+1
    ldy kindArg
    jsr assignDecl
    jmp checkStack
.endproc

; CHKW var, off, value
.proc opChkW
    jsr fetchPlace
    jsr fetchWord
    sta rttExpect
    stx rttExpect+1
    jsr loadPlace
    sta rttActual
    stx rttActual+1
    LDAX strWord
    jmp rttCheck16
.endproc

; CHKB var, off, value
.proc opChkB
    jsr fetchPlace
    jsr fetch
    sta rttExpect
    ldy #0
    lda (PLACE),y
    sta rttActual
    LDAX strByte
    jmp rttCheck8
.endproc

; CHKS var, off, text
.proc opChkS
    jsr fetchPlace
    jsr loadPlace
    sta STRP
    stx STRP+1
    ldy #0
L1: lda (SCRIPT),y
    beq L2
    iny
    cmp (STRP),y
    bne FL
    bra L1
L2: sty strLen
    tya
    ldy #0
    cmp (STRP),y                ; The length
    bne FL
    jmp skipText
FL: LDAX strString
    jmp rttFail
.endproc

; DIFF var1, off1, var2, off2
.proc opDiff
    jsr fetchPlace
    jsr loadPlace
    sta count
    stx count+1
    jsr fetchPlace
    jsr loadPlace
    cmp count
    bne :+
    cpx count+1
    beq FL
:   rts
FL: LDAX strShared
    jmp rttFail
.endproc

; DIFFV var1, var2
.proc opDiffV
    jsr fetchVar
    lda vars,x
    sta count
    lda vars+1,x
    sta count+1
    jsr fetchVar
    lda vars,x
    cmp count
    bne :+
    lda vars+1,x
    cmp count+1
    beq FL
:   rts
FL: LDAX strShared
    jmp rttFail
.endproc

; SETC var, off, index, char
.proc opSetC
    jsr fetchPlace
    jsr loadPlace
    sta STRP
    stx STRP+1
    jsr fetch
    tax
    jsr fetch                   ; Keeps X
    phx
    ply
    sta (STRP),y
    rts
.endproc

; FREE decl, kind, var
.proc opFree
    jsr fetchWord
    sta declArg
    stx declArg+1
    jsr fetch
    sta kindArg
    jsr fetchVar
    lda vars,x
    pha
    lda vars+1,x
    tax
    pla
    jsr pusheax
    lda declArg
    ldx declArg+1
    ldy kindArg
    jsr freeDecl
    jmp checkStack
.endproc

; KEEP var
.proc opKeep
    jsr fetchVar
    lda vars,x
    sta kept
    lda vars+1,x
    sta kept+1
    rts
.endproc

; KEPT var
.proc opKept
    jsr fetchVar
    lda kept
    sta rttExpect
    lda kept+1
    sta rttExpect+1
    lda vars,x
    sta rttActual
    lda vars+1,x
    sta rttActual+1
    LDAX strKept
    jmp rttCheck16
.endproc

; EMPTY
.proc opEmpty
    ldx #3
:   lda HEAP_TOP,x
    bne FL
    dex
    bpl :-
    rts
FL: LDAX strNotEmpty
    jmp rttFail
.endproc
