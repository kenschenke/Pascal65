;
; test6.s
;
; Identifiers of every length. The reserved words are 2 to 14 characters,
; and the tokenizer looks a word up in the list for its length. A word of
; 1 or 15 or more characters has no list: looking it up read past the
; table, and SetSoundDoneCallback (Sound's interface) came out as a
; reserved word.

.include "tokenizer.inc"
.include "cbm_kernal.inc"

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
    IDENT "abcdefghijklmnopqrstuvwx"
    .byte tzLineNum, $09, $00
    IDENT "abcdefghijklmnopqrstuvwxyz12345"
    IDENT "abcdefghijklmnopqrstuvwxyz123456"
    .byte tzLineNum, $0a, $00
    IDENT "abcdefghijklmnopqrstuvwxyzabcdefghijklmn"
    .byte tzLineNum, $0b, $00
    IDENT "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijk"
    .byte tzLineNum, $0c, $00
    IDENT "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyzabcdefghijkl"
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
