;;;
 ; ovlmgr.inc
 ; Ken Schenke (kenschenke@gmail.com)
 ;
 ; The overlay manager (plans/overlays.md)
 ;
 ; Copyright (c) 2026
 ; Use of this source code is governed by an MIT-style
 ; license that can be found in the LICENSE file or at
 ; https://opensource.org/licenses/MIT
;;;

; This is runtime code, but it isn't in the runtime: only a program with
; overlay units has it, so no other program pays for it. ovlmgr.s
; assembles it twice, at OVLMGR_ORG_A and OVLMGR_ORG_B, and the linker
; puts it at a page in the program, after the overlay table's stub
; (rtlayout.inc). The copies differ only in their addresses' high bytes,
; which tells the linker which bytes to relocate. Its variables
; (OVLMGR_BSS bytes) follow it in memory, outside the PRG.
;
; The stub calls ovlInit, its first byte, with the table's address once
; the runtime is ready. ovlInit points the runtime's overlay entries
; (RT_CALLOVLROUTINE to RT_CALLOVLINIT, asm.inc) here. The jump table is
; in RAM in both runtime modes.
;
; The first switch reads the overlay file into the cache in bank 5
; (OVL_CACHE_BASE), one byte at a time with 32-bit stores: KERNAL LOAD
; into another bank isn't reliable from a running program (the Net
; library found the same). The first switch, not ovlInit, reads it, so
; the program's exit handler is set if the file is missing or short. A
; switch is a DMA copy from the cache to the window.
;
; A call into an overlay unit from outside it (callOvlRoutine) pushes the
; caller's overlay and real return address on the return stack, switches
; to the routine's overlay and calls it through the runtime's callRoutine
; (RT_CALLROUTINE), with the thunk's bytes as its inline bytes. The
; routine's stack frame then returns to the thunk's JMP ovlReturn, which
; pops the entry, puts the caller's overlay back in the window if it was
; in one and returns to the caller. Nothing the return path carries is in
; a register or zero page: a function's result is in its stack frame. A
; call inside an overlay, or to resident code, doesn't come here.
;
; @ of an overlay routine gives the address of a thunk, so a routine
; pointer stays an address any caller can jump to: a call through it in
; the program (JRP) or a library's (rtLibCallRoutine). The code @ makes
; calls ovlMakeThunk ("ovlthunk", which the linker defines), which finds
; or makes the routine's thunk in a pool in the variables, so two @ of
; one routine are equal. A thunk is JSR ovlPtrCall, the overlay and the
; routine's address. The routine's stack frame is active when the thunk
; runs, so ovlPtrCall pushes the frame's return address on the return
; stack, puts ovlReturn's there, switches and jumps to the routine. It
; can't switch in an interrupt (a library's callback): there it raises
; rteUnimplementedRuntimeFeature.
;
; Errors print "overlay " and raise rteFileIOFailed (the file is missing
; or short), rteStackOverflow (OVL_STACK_DEPTH calls nested),
; rteOutOfMemory (more than OVL_THUNKS overlay routines' addresses taken)
; or rteUnimplementedRuntimeFeature (a thunk called in an interrupt).

; The runtime's zero page (runtime.inc can't be included under the 4510)
rtPtr1 = ZP_PTR1L
rtPtr3 = ZP_PTR3L
rtPtr4 = ZP_PTR4L

OVL_LFN = 14                ; the overlay file's logical file
OVL_SA = 14                 ; and secondary address
OVL_STACK_DEPTH = 64        ; the most overlay calls nested
OVL_THUNKS = 40             ; the most overlay routines @ can name
OVL_THUNK_SIZE = 6          ; JSR ovlPtrCall, the overlay, the address
.assert OVL_THUNKS * OVL_THUNK_SIZE < 256, error, "the pool is Y-indexed"

mgrStart:

; The stub calls this with the overlay table's address in A/X. It starts
; with no overlay in the window and the file not read, so a program run
; again from memory reads it again.
ovlInit:
    sta ovlTable
    stx ovlTable+1
    lda #0
    sta ovlLoaded
    sta currentOvl
    sta ovlDepth
    sta thkEnd
    lda #<callOvlRoutine
    sta RT_CALLOVLROUTINE+1
    lda #>callOvlRoutine
    sta RT_CALLOVLROUTINE+2
    lda #<callOvlRoutine2
    sta RT_CALLOVLROUTINE2+1
    lda #>callOvlRoutine2
    sta RT_CALLOVLROUTINE2+2
    lda #<callOvlInit
    sta RT_CALLOVLINIT+1
    lda #>callOvlInit
    sta RT_CALLOVLINIT+2
    rts

; RT_CALLOVLROUTINE: the level, the overlay and the routine's address
; follow the JSR. RT_CALLOVLROUTINE2: the overlay and the address, for a
; routine at level 2. pushFrame left the routine's frame on the CPU stack
; under the return address, where callRoutine expects it.
callOvlRoutine:
    pla                     ; The return address, the JSR's last byte
    sta rtPtr3
    pla
    sta rtPtr3+1
    ldy #1
    lda (rtPtr3),y          ; The level
    iny
    bra CC

callOvlRoutine2:
    pla
    sta rtPtr3
    pla
    sta rtPtr3+1
    ldy #1
    lda #2                  ; Level 2

CC: sta thunk
    lda (rtPtr3),y          ; The overlay
    sta ovlTarget
    iny
    lda (rtPtr3),y          ; The routine's address
    sta thunk+1
    iny
    lda (rtPtr3),y
    sta thunk+2

    ; Push the caller's overlay and its return address less one, past
    ; the inline bytes
    ldx ovlDepth
    cpx #OVL_STACK_DEPTH
    bcc :+
    lda #rteStackOverflow
    jmp ovlError
:   tya
    clc
    adc rtPtr3
    sta stkLo,x
    lda rtPtr3+1
    adc #0
    sta stkHi,x
    lda currentOvl
    sta stkOvl,x
    inc ovlDepth

    lda ovlTarget
    jsr ovlSwitch

    ; callRoutine reads the thunk as its inline bytes and gives the frame
    ; the thunk's JMP as its return address
    lda #>(thunk-1)
    pha
    lda #<(thunk-1)
    pha
    jmp RT_CALLROUTINE

; The inline bytes for callRoutine, then where the routine returns
thunk:
    .byte 0                 ; The level
    .word 0                 ; The routine's address
    jmp ovlReturn

; This pops the return stack, puts the caller's overlay back in the
; window if it was in one and returns to the caller.
ovlReturn:
    dec ovlDepth
    ldx ovlDepth
    lda stkLo,x
    clc
    adc #1
    sta ovlJmp
    lda stkHi,x
    adc #0
    sta ovlJmp+1
    lda stkOvl,x
    beq :+                  ; The caller is resident
    jsr ovlSwitch
:   jmp (ovlJmp)

; "ovlthunk": @ of an overlay routine calls this in place of the
; runtime's pushEax, with the routine's address in A/X, its level in sreg
; and its overlay in sreg+1. It finds the routine's thunk in the pool, or
; makes one, and pushes the routine pointer with the thunk's address and
; 0 in sreg+1.
ovlMakeThunk:
    sta thkAddr
    stx thkAddr+1
    ldy #0
TL: cpy thkEnd
    beq TN
    lda thkPool+3,y
    cmp ZP_SREGH
    bne :+
    lda thkPool+4,y
    cmp thkAddr
    bne :+
    lda thkPool+5,y
    cmp thkAddr+1
    beq TF
:   tya
    clc
    adc #OVL_THUNK_SIZE
    tay
    bra TL

TN: cpy #OVL_THUNKS * OVL_THUNK_SIZE
    bcc :+
    lda #rteOutOfMemory
    jmp ovlError
:   lda #OC_JSR
    sta thkPool,y
    lda #<ovlPtrCall
    sta thkPool+1,y
    lda #>ovlPtrCall
    sta thkPool+2,y
    lda ZP_SREGH
    sta thkPool+3,y
    lda thkAddr
    sta thkPool+4,y
    lda thkAddr+1
    sta thkPool+5,y
    tya
    clc
    adc #OVL_THUNK_SIZE
    sta thkEnd

TF: lda #0
    sta ZP_SREGH
    tya
    clc
    adc #<thkPool
    pha
    lda #>thkPool
    adc #0
    tax
    pla
    jmp RT_PUSHEAX

; A thunk calls this, with the overlay and the routine's address after
; the JSR. The routine's stack frame is the current one. Called in an
; interrupt, it raises rteUnimplementedRuntimeFeature: a switch there
; would change the window under the code it interrupted.
ovlPtrCall:
    php
    pla
    and #$04                ; The I flag
    beq :+
    lda #rteUnimplementedRuntimeFeature
    jmp ovlError
:   pla                     ; The return address, the JSR's last byte
    sta rtPtr3
    pla
    sta rtPtr3+1
    ldy #1
    lda (rtPtr3),y          ; The overlay
    sta ovlTarget
    iny
    lda (rtPtr3),y          ; The routine's address
    sta ovlJmp
    iny
    lda (rtPtr3),y
    sta ovlJmp+1

    ; Push the caller's overlay and the frame's return address (less
    ; one), at stackP - 8, and put ovlReturn's there
    ldx ovlDepth
    cpx #OVL_STACK_DEPTH
    bcc :+
    lda #rteStackOverflow
    jmp ovlError
:   lda ZP_STACKFRAMEL
    sec
    sbc #8
    sta rtPtr3
    lda ZP_STACKFRAMEH
    sbc #0
    sta rtPtr3+1
    ldy #0
    lda (rtPtr3),y
    sta stkLo,x
    lda #<(ovlReturn-1)
    sta (rtPtr3),y
    iny
    lda (rtPtr3),y
    sta stkHi,x
    lda #>(ovlReturn-1)
    sta (rtPtr3),y
    lda currentOvl
    sta stkOvl,x
    inc ovlDepth

    lda ovlTarget
    jsr ovlSwitch
    jmp (ovlJmp)

; RT_CALLOVLINIT: the program's startup calls an overlay unit's init
; block with the overlay and the block's address after the JSR. This
; loads the overlay, calls the block, which ends with an RTS, and puts
; the overlay that was in the window back.
callOvlInit:
    tsx
    lda $0101,x             ; The return address, the JSR's last byte
    sta rtPtr1
    lda $0102,x
    sta rtPtr1+1
    ldy #1
    lda (rtPtr1),y          ; The overlay
    sta ovlTarget
    iny
    lda (rtPtr1),y          ; The block's address
    sta ovlJmp
    iny
    lda (rtPtr1),y
    sta ovlJmp+1
    lda $0101,x             ; Return past the three bytes
    clc
    adc #3
    sta $0101,x
    bcc :+
    inc $0102,x
:   lda currentOvl
    pha
    lda ovlTarget
    jsr ovlSwitch
    jsr IB
    pla
    beq :+
    jsr ovlSwitch
:   rts
IB: jmp (ovlJmp)

; This copies overlay A (from 1) from the cache to the window, unless it
; is already there, reading the file into the cache first if it hasn't
; been. It changes rtPtr1, rtPtr3 and rtPtr4.
ovlSwitch:
    cmp currentOvl
    bne :+
    rts
:   pha
    lda ovlLoaded
    bne :+
    jsr ovlLoadCache
:   pla
    sta currentOvl

    ; Its entry in the table
    sec
    sbc #1
    asl a
    asl a
    .assert OVLENT_SIZE = 4, error, "ovlSwitch multiplies by 4"
    clc
    adc #OVLTAB_ENTRIES
    clc
    adc ovlTable
    sta rtPtr3
    lda ovlTable+1
    adc #0
    sta rtPtr3+1
    ldy #OVLENT_LENGTH
    lda (rtPtr3),y
    sta dmaCount
    iny
    lda (rtPtr3),y
    sta dmaCount+1
    ora dmaCount
    beq SD                  ; A count of 0 would copy 64K
    ldy #OVLENT_OFFSET      ; Its address in the cache's bank
    lda (rtPtr3),y
    clc
    adc #<OVL_CACHE_BASE
    sta dmaSrc
    iny
    lda (rtPtr3),y
    adc #>OVL_CACHE_BASE
    sta dmaSrc+1

    ; The window's address
    lda ovlTable
    sta rtPtr3
    lda ovlTable+1
    sta rtPtr3+1
    ldy #OVLTAB_WINDOW
    lda (rtPtr3),y
    sta dmaDst
    iny
    lda (rtPtr3),y
    sta dmaDst+1

    lda #0
    sta $d702               ; Job list bank
    sta $d704               ; Job list megabyte
    lda #>dmaJob
    sta $d701
    lda #<dmaJob
    sta $d705               ; Start the enhanced-mode DMA job
SD: rts

; This reads the overlay file, named in the table, from the unit the
; program came from into the cache. It must hold its load address and
; exactly the bytes the table gives (OVLTAB_SIZE). It changes rtPtr1,
; rtPtr3 and rtPtr4.
ovlLoadCache:
    ; The name, then ",p,r"
    lda ovlTable
    clc
    adc #OVLTAB_NAME
    sta rtPtr3
    lda ovlTable+1
    adc #0
    sta rtPtr3+1
    ldy #0
:   lda (rtPtr3),y
    beq :+
    sta ovlName,y
    iny
    cpy #OVLTAB_NAME_LEN
    bne :-
:   ldx #0
:   lda strRead,x
    sta ovlName,y
    iny
    inx
    cpx #4
    bne :-
    tya
    ldx #<ovlName
    ldy #>ovlName
    jsr SETNAM
    lda #OVL_LFN
    ldx DEVNUM
    bne :+
    ldx #8
:   ldy #OVL_SA
    jsr SETLFS
    jsr OPEN
    bcs LF
    ldx #OVL_LFN
    jsr CHKIN
    bcs LC

    ; The load address
    jsr CHRIN
    jsr READST
    bne LC
    jsr CHRIN
    jsr READST
    bne LC

    ; rtPtr3/rtPtr4 are a 32-bit pointer to the cache
    lda #<OVL_CACHE_BASE
    sta rtPtr3
    lda #>OVL_CACHE_BASE
    sta rtPtr3+1
    lda #^OVL_CACHE_BASE
    sta rtPtr4
    lda #0
    sta rtPtr4+1
    sta ovlCount
    sta ovlCount+1
    lda ovlTable            ; For the size
    sta rtPtr1
    lda ovlTable+1
    sta rtPtr1+1

LR: jsr CHRIN
    ldz #0
    nop                     ; 32-bit pointer
    sta (rtPtr3),z
    inw rtPtr3
    inc ovlCount
    bne :+
    inc ovlCount+1
:   jsr READST
    bne LS
    jsr atSize              ; More than the table's size?
    bne LR
    bra LC

LS: and #$bf                ; Anything but EOF is an error
    bne LC
    jsr atSize
    bne LC                  ; Short

    jsr closeOvlFile
    lda #1
    sta ovlLoaded
    ldz #0
    rts

LC: jsr closeOvlFile
LF: ldz #0
    lda #rteFileIOFailed
    ; Fall through to ovlError

; This prints "overlay " and raises runtime error A
ovlError:
    pha
    ldx #0
:   lda strOverlay,x
    beq :+
    jsr CHROUT
    inx
    bne :-
:   pla
    jmp RT_RUNTIMEERROR

; The zero flag is set if ovlCount is the table's size
atSize:
    ldy #OVLTAB_SIZE
    lda (rtPtr1),y
    cmp ovlCount
    bne :+
    iny
    lda (rtPtr1),y
    cmp ovlCount+1
:   rts

closeOvlFile:
    lda #OVL_LFN
    jsr CLOSE
    jmp CLRCHN

; The DMA job that copies an overlay from the cache to the window
dmaJob:
    .byte $0b               ; Option: F018B job format
    .byte $00               ; End of options
    .byte $00               ; Command: copy
dmaCount: .word 0
dmaSrc: .word 0
    .byte ^OVL_CACHE_BASE   ; Source bank
dmaDst: .word 0
    .byte $00               ; Destination bank
    .byte $00               ; Sub-command
    .word $0000             ; Modulo

strRead: .byte ",p,r"
strOverlay: .byte 13, "overlay ", 0

mgrEnd:

; The variables, after the code, outside the PRG
ovlTable = mgrEnd           ; .word the overlay table's address
ovlLoaded = mgrEnd + 2      ; non-zero once the cache holds the file
currentOvl = mgrEnd + 3     ; the overlay in the window, or 0 for none
ovlTarget = mgrEnd + 4      ; the overlay a call goes to
ovlDepth = mgrEnd + 5       ; entries on the return stack
ovlJmp = mgrEnd + 6         ; .word an address to jump to
ovlCount = mgrEnd + 8       ; .word bytes read from the file
ovlName = mgrEnd + 10       ; the file's name and ",p,r"
stkOvl = ovlName + OVLTAB_NAME_LEN + 4  ; the return stack: the caller's
stkLo = stkOvl + OVL_STACK_DEPTH        ; overlay and its return address
stkHi = stkLo + OVL_STACK_DEPTH         ; less one
thkEnd = stkHi + OVL_STACK_DEPTH        ; the thunks' bytes in the pool
thkAddr = thkEnd + 1                    ; .word a routine's address
thkPool = thkAddr + 2                   ; the thunks
mgrBssEnd = thkPool + OVL_THUNKS * OVL_THUNK_SIZE
