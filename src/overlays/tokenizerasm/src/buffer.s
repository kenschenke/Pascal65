;
; buffer.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Routines for reading a source file. A whole line of source is read at a
; time and stored in a buffer. The current character can be retrieved, the
; next character can be returned and the current character can be put back.

.include "tokenizer.inc"
.include "zeropage.inc"
.include "asmlib.inc"
.include "cbm_kernal.inc"
.include "c64.inc"
.include "buffer.inc"
.include "error.inc"

.export openSourceFile, closeSourceFile, getCurrentChar, getChar, putBackChar, getLine
.export lineNumberChanged

.import currentLineNumber

BUFFER_LENGTH = MAX_LINE_LENGTH + 2 ; the characters, the CR and a zero

.bss

buffer: .res BUFFER_LENGTH          ; Current input line buffer
pBufChar: .res 2                    ; Pointer into buffer to current character
lineNumberChanged: .res 1
srcDevice: .res 1                   ; the disk the source is on
lineTooLong: .res 1                 ; non-zero if getLine dropped characters

.code

; This routine opens the source file. The null-terminated filename
; is passed in A/X. It is searched for: the work disk, then the system
; disk (locateFile).
.proc openSourceFile
    ; Make sure the file exists first
    pha
    phx
    ldy #0
    ldz #0
    jsr locateFile
    sta srcDevice
    cmp #0
    bne :+
    ; The file does not exist
    pla
    pla
    lda #errSourceFileOpenFailed
    ldx #0
    ldy #0
    jsr compilerError
    sec
    rts
    ; Make CBM DOS filename (append ",s,r")
:   plx
    pla
    ldy #0
    ldz #0
    sec
    jsr makeFilename
    ; Call SETNAM
    jsr SETNAM
    ; Call SETLFS
    ldx srcDevice
    lda #1
    tay
    iny
    jsr SETLFS
    jsr OPEN
    ldx #1
    jsr CHKIN
    
    ; Clear the input buffer
    lda #0
    sta lineTooLong
    tax
:   sta buffer,x
    inx
    cpx #BUFFER_LENGTH
    bne :-

    ; Set the current character pointer
    lda #<buffer
    sta pBufChar
    lda #>buffer
    sta pBufChar+1

    ; Clear the current line number
    lda #0
    sta currentLineNumber
    sta currentLineNumber+1

    clc
    rts
.endproc

.proc closeSourceFile
    lda #1
    jsr CLOSE
    ldx #0
    jsr CHKIN
    rts
.endproc

; This routine returns the current character from the input line buffer.
; It does not advance to the next character.
;
; The character is returned in A.
.proc getCurrentChar
    lda pBufChar
    sta ptr1
    lda pBufChar+1
    sta ptr1+1
    ldy #0
    lda (ptr1),y
    rts
.endproc

; This routine returns the current character from the line input buffer.
; The character pointer is advanced to the next character. If the input
; buffer is empty, a new line is read from the source file.
.proc getChar
    jsr getCurrentChar

    cmp #CH_EOF
    bne :+
    rts

:   cmp #0
    bne :+
    jsr getLine
    jmp getCurrentChar

:   inc pBufChar
    bne :+
    inc pBufChar+1
:   jmp getCurrentChar
.endproc

; This routine reads a line from the source file and resets the
; current character pointer to the start of the line. A line of more than
; MAX_LINE_LENGTH characters is errSourceLineTooLong, reported on its own
; line once its CR is read: the characters past the limit are dropped.
.proc getLine
    ; Reset pBufChar to the beginning of the buffer
    lda #<buffer
    sta pBufChar
    lda #>buffer
    sta pBufChar+1

    ; Check for EOF
    lda STATUS
    cmp #$40
    bne :+

    ; End of file
    lda #CH_EOF
    sta buffer
    rts

:   ldy #0

L1: jsr CHRIN
    cmp #13
    beq L3                  ; Branch at the end of the line
    cpy #MAX_LINE_LENGTH
    bcs L2                  ; Branch if the buffer is full
    sta buffer,y
    iny
    bra L1

    ; The line is too long. Drop the character and read on to the CR, or
    ; to the end of the file, if the last line has none.
L2: lda #1
    sta lineTooLong
    bit STATUS
    bvc L1                  ; Branch if not at the end of the file

    ; CR found - end of line
L3: lda #13
    sta buffer,y
    iny
    lda #0
    sta buffer,y
    inc currentLineNumber
    bne :+
    inc currentLineNumber+1
:   lda #1
    sta lineNumberChanged
    lda lineTooLong
    beq L4
    lda #0
    sta lineTooLong
    lda #errSourceLineTooLong
    ldx currentLineNumber
    ldy currentLineNumber+1
    jmp compilerError
L4: rts
.endproc

.proc putBackChar
    lda pBufChar
    sec
    sbc #1
    sta pBufChar
    lda pBufChar+1
    sbc #0
    sta pBufChar+1
    rts
.endproc
