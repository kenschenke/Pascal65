;
; test6.s
;
; Identifiers of every length. The reserved words are 2 to 14 characters,
; and the tokenizer looks a word up in the list for its length. A word of
; 1 or 15 or more characters has no list: looking it up read past the
; table, and SetSoundDoneCallback (Sound's interface) came out as a
; reserved word.
;
; An identifier longer than MAX_IDENT_LENGTH (23) is errIdentifierTooLong
; and is cut to 23 characters: the six on lines 8 to 12 are.

.include "tokenizer.inc"
.include "cbm_kernal.inc"
.include "error.inc"

.export runTest6
.import checkTokens

; An identifier's token: its code, its length and its name in lowercase
.macro IDENT name
    .byte tzIdentifier, .strlen(name), name
.endmacro

.data

sourceFn: .asciiz "test6.pas"
test6Msg: .asciiz "Running Test 6 "

test6Desc: .addr sourceFn, results, resultsEnd
    .byte 6, errIdentifierTooLong
    .word 12

results:
    .byte tzLineNum, $03, $00
    IDENT "a"
    IDENT "ab"
    IDENT "x1"
    IDENT "abcdefghijkl"
    IDENT "abcdefghijklm"
    .byte tzLineNum, $04, $00
    .byte tzToken, tcIMPLEMENTATION
    IDENT "implementatiox"
    IDENT "implementations"
    .byte tzLineNum, $05, $00
    IDENT "setsounddonecallback"
    IDENT "setsoundzonecallback"
    IDENT "setcollisioncallback"
    ; Sound's and Sprites' declarations as their interfaces have them
    .byte tzLineNum, $06, $00
    .byte tzToken, tcPROCEDURE
    IDENT "setsounddonecallback"
    .byte tzToken, tcLParen
    IDENT "callback"
    .byte tzToken, tcColon
    IDENT "sounddonecb"
    .byte tzToken, tcRParen
    .byte tzToken, tcSemicolon
    .byte tzLineNum, $07, $00
    .byte tzToken, tcPROCEDURE
    IDENT "setcollisioncallback"
    .byte tzToken, tcLParen
    IDENT "callback"
    .byte tzToken, tcColon
    IDENT "spritecollisioncb"
    .byte tzToken, tcRParen
    .byte tzToken, tcSemicolon
    .byte tzLineNum, $08, $00
    IDENT "abcdefghijklmnop"
    ; From here on each is cut to 23 characters
    IDENT "abcdefghijklmnopqrstuvw"
    .byte tzLineNum, $09, $00
    IDENT "abcdefghijklmnopqrstuvw"
    IDENT "abcdefghijklmnopqrstuvw"
    .byte tzLineNum, $0a, $00
    IDENT "abcdefghijklmnopqrstuvw"
    .byte tzLineNum, $0b, $00
    IDENT "abcdefghijklmnopqrstuvw"
    .byte tzLineNum, $0c, $00
    IDENT "abcdefghijklmnopqrstuvw"
    .byte tzLineNum, $0d, $00
    .byte tzToken, tcEND
    .byte tzToken, tcPeriod
    .byte tzToken, tcEndOfFile
resultsEnd:

.code

.proc runTest6
    ldx #0
:   lda test6Msg,x
    beq :+
    jsr CHROUT
    inx
    bne :-

:   lda #<test6Desc
    ldx #>test6Desc
    jmp checkTokens
.endproc
