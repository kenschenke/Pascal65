;
; test7.s
;
; Line lengths. A line holds MAX_LINE_LENGTH (120) characters and its CR:
; a string literal of a whole line is one token. A line of 80 characters
; was cut at 79 before, and the rest read as the next line. A line of 121
; is errSourceLineTooLong, reported on its own line, and its last
; character (a semicolon) is dropped.

.include "tokenizer.inc"
.include "cbm_kernal.inc"
.include "error.inc"

.export runTest7
.import checkTokens

; A string literal's token: the quotes and the first n of the digits
; (test7.pas repeats 0 to 9). Both literals end in 0 to 7.
.macro DIGITS n
    .assert n .mod 10 = 8, error, "DIGITS takes 10k + 8 digits"
    .byte tzString, n + 2, "'"
    .repeat n / 10
    .byte "0123456789"
    .endrepeat
    .byte "01234567'"
.endmacro

.data

sourceFn: .asciiz "test7.pas"
test7Msg: .asciiz "Running Test 7 "

test7Desc: .addr sourceFn, results, resultsEnd
    .byte 1, errSourceLineTooLong
    .word 5

results:
    .byte tzLineNum, $03, $00
    DIGITS 118
    .byte tzLineNum, $04, $00
    DIGITS 78
    .byte tzLineNum, $05, $00
    DIGITS 118
    .byte tzLineNum, $06, $00
    .byte tzToken, tcEND
    .byte tzToken, tcPeriod
    .byte tzToken, tcEndOfFile
resultsEnd:

.code

.proc runTest7
    ldx #0
:   lda test7Msg,x
    beq :+
    jsr CHROUT
    inx
    bne :-

:   lda #<test7Desc
    ldx #>test7Desc
    jmp checkTokens
.endproc
