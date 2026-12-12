;
; memheap.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2025
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Memory heap routines

.include "zeropage.inc"
.include "error.inc"
.include "4510macros.inc"
.include "heapstats.inc"

.export initMemHeap, heapAlloc, heapFree, getMemHeapForBank, clearMemHeap
.export getHeapStats, resetHeapPeak
.ifdef __DEBUG__
.export isHeapAllocated
.endif

.import ltUint32, runtimeError, isQZero, memFill
.ifdef __DEBUG__
.import rtPushQ, rtPopQ
.endif

.bss

bankIndex: .res 1
allocSize: .res 2
splitMode: .res 1
triedDefrag: .res 1
runActive: .res 1
runSize: .res 2

NUM_BANKS = 3

; Each bank has caches that save walking the MAT. They describe the MAT
; exactly, so blocks land where a full walk would put them. initMemHeap and
; clearMemHeap reset them and heapAllocBank, heapFree and trimFreeBlocks keep
; them up to date. After defragHeap (splitMode) the free counts are no longer
; kept, so heapAllocBank walks the MAT until the heap is reset. The other
; caches are kept (rebuildCheckpoints and splitCheckpoint). A debug build
; checks them after every allocation and free (verifyHeap).

; The low 16 bits of the address of each bank's terminating MAT entry. The
; upper bytes are the bank's (see memBanks).
matEnd: .res NUM_BANKS * 2

; The low 16 bits of the address just past each bank's last block
endAddr: .res NUM_BANKS * 2

; The number of free entries in each bank by size. An entry counts in bucket
; (size AND BUCKETS-1). heapAllocBank skips the MAT walk when the bucket for
; the request is empty, because no free entry can then be an exact fit.
BUCKETS = 64
freeCntLo: .res NUM_BANKS * BUCKETS
freeCntHi: .res NUM_BANKS * BUCKETS

; Checkpoints so heapFree can start its walk near the block. Checkpoint i is
; the low 16 bits of the address of MAT entry i * CKPT_SPACING. ckptCount is
; the number of valid checkpoints in each bank: one for each existing entry
; at a multiple of CKPT_SPACING, up to CKPT_MAX.
CKPT_SPACING = 128
CKPT_MAX = 64
ckptCount: .res NUM_BANKS
ckptLo: .res NUM_BANKS * CKPT_MAX
ckptHi: .res NUM_BANKS * CKPT_MAX

; bankIndex * 64, the offset of the current bank in freeCntLo/Hi and
; ckptLo/Hi (see setBankOff)
bankOff: .res 1
.assert BUCKETS = 64 && CKPT_MAX = 64, error, "setBankOff multiplies by 64"
.assert NUM_BANKS <= 4, error, "setBankOff handles bank indexes 0 to 3"
.assert CKPT_SPACING = 128, error, "checkpoint math assumes 256-byte spacing"

; The heap's statistics (HEAPSTATS in heapstats.inc), for measuring what a
; compile needs (plans/compilermem.md). heapAlloc, heapFree and
; trimFreeBlocks keep them, clearMemHeap resets them and resetHeapPeak
; starts the peaks again from the current values. The span is the bytes the
; banks can no longer give a new entry: each bank's blocks up to its last,
; free or not, and its MAT, terminator not counted. It only grows when a
; new entry is added (heapAllocBank) and only shrinks when entries are
; trimmed.
heapStats:
hsUsed: .res 3              ; bytes in allocated blocks
hsBlocks: .res 2            ; allocated blocks
hsSpan: .res 3              ; the banks' span
hsPeakUsed: .res 3          ; the most hsUsed has been
hsPeakBlocks: .res 2        ; hsBlocks then
hsPeakSpan: .res 3          ; the most hsSpan has been
HS_SIZE = * - heapStats
HS_PEAK = hsPeakUsed - heapStats    ; a value's peak is this far after it
.assert HS_SIZE = .sizeof(HEAPSTATS), error, "HEAPSTATS in heapstats.inc"
.assert HS_PEAK = hsPeakSpan - hsSpan, error, "peaks follow their values"
.assert HS_PEAK = hsPeakBlocks - hsBlocks, error, "peaks follow values"
.assert hsBlocks = hsUsed + 3, error, "addStat copies hsBlocks with hsUsed"
statVal: .res 2             ; addStat's and subStat's operand
qSave: .res 4               ; heapAlloc's result

.ifdef __DEBUG__
vEntries: .res 2
vTally: .res BUCKETS
.endif

.data

; Each bank's heap and MAT lie inside one 64k bank. The MAT walks in
; heapAllocBank and heapFree rely on this: they do 16-bit math on the MAT
; pointer and the block address and leave the upper two bytes alone.
BANK1_BOTTOM = $12000
BANK1_TOP = $1cffa
BANK4_BOTTOM = $42000
BANK4_TOP = $4fffa
BANK5_BOTTOM = $50000
BANK5_TOP = $5effa
.assert (BANK1_BOTTOM >> 16) = (BANK1_TOP >> 16), error, "bank 1 spans 64k"
.assert (BANK4_BOTTOM >> 16) = (BANK4_TOP >> 16), error, "bank 4 spans 64k"
.assert (BANK5_BOTTOM >> 16) = (BANK5_TOP >> 16), error, "bank 5 spans 64k"

; The bottom and top of each bank, in the order of heapBottom and heapTop
; (see loadBank). There are NUM_BANKS of them.
memBanks:
    .dword BANK1_BOTTOM, BANK1_TOP  ; bank 1
    .dword BANK4_BOTTOM, BANK4_TOP  ; bank 4
    .dword BANK5_BOTTOM, BANK5_TOP  ; bank 5
.assert * - memBanks = NUM_BANKS * 8, error, "memBanks needs NUM_BANKS banks"
.assert heapTop = heapBottom + 4, error, "loadBank copies heapBottom/heapTop"

.code

; Memory Allocation Table (MAT)
; Each entry in the MAT is two bytes: the length of the allocation for this
; entry. The high bit of the second byte is 0 if the block is currently
; unallocated.
; Blocks are contiguous, so an entry has no pointer. The address of a block is
; the bottom of the heap plus the lengths of all the entries before it.
; The MAT is at the end of the heap and grows downward until the heap is full.
; The end of the MAT is signaled by two $00 bytes.

; The MAT is scanned for a free block of exactly the requested size.
; If there is none then a new block of the requested size is allocated
; and added to the end of the MAT. Free blocks at the end of the MAT
; are released when a block is freed (see trimFreeBlocks).
;
; A free block larger than the request is not used. That would be a
; best fit, but doing so crashes the compiler (icodetest test 16).

; This routine initializes the memory banks. It empties bank 0's first entry,
; so clearMemHeap, which it falls into, has no entry to keep.
.proc initMemHeap
    ldq memBanks+4          ; Bank 0's heap top: its first MAT entry
    stq ptr1
    lda #0
    sta bankIndex           ; endMatHere records the entry for a bank
    jsr endMatHere
    ; Fall through to clearMemHeap
.endproc

; This routine clears the memory heap, leaving only the first entry.
; The first entry is the error messages.
.proc clearMemHeap
    lda #0
    sta splitMode
    sta bankIndex
    ldx #HS_SIZE - 1
:   sta heapStats,x
    dex
    bpl :-

L1: jsr loadBank
    bcs DN                  ; No more banks
    ldq heapTop
    stq ptr1

    ; The first bank keeps its first entry
    lda bankIndex
    bne L2
    dew ptr1
    dew ptr1

    ; Make the entry at ptr1 the terminating entry
L2: jsr endMatHere
    jsr resetBankCaches
    lda bankIndex
    bne L3
    jsr keepFirstEntry

    ; Next memory bank
L3: inc bankIndex
    bra L1

DN: jmp resetHeapPeak       ; The peaks start from the first entry
.endproc

; Returns the address of the heap's statistics (HEAPSTATS) in A/X
.proc getHeapStats
    lda #<heapStats
    ldx #>heapStats
    rts
.endproc

; Starts the peaks in the heap's statistics again from the current values.
; Each peak is 8 bytes after its value.
.proc resetHeapPeak
    ldx #HS_PEAK - 1
:   lda heapStats,x
    sta heapStats+HS_PEAK,x
    dex
    bpl :-
    rts
.endproc

; Adds allocSize plus 2 (its MAT entry) to hsSpan and raises hsPeakSpan to
; it. Changes A, X and statVal.
.proc addSpan
    lda allocSize
    sta statVal
    lda allocSize+1
    sta statVal+1
    ; Fall through
.endproc

; Adds statVal plus 2 (its MAT entry) to hsSpan, as addSpan does
.proc addSpanVal
    ldx #hsSpan - heapStats
    sec                     ; The carry and the inc add the 2
    inc statVal
    bne addStat
    inc statVal+1
    ; Fall through
.endproc

; Adds statVal plus the carry to the 3-byte statistic at heapStats+X (hsUsed
; or hsSpan) and raises its peak to it. A peak of hsUsed takes hsBlocks
; with it. Changes A, X and Y.
.proc addStat
    lda heapStats,x
    adc statVal
    sta heapStats,x
    lda heapStats+1,x
    adc statVal+1
    sta heapStats+1,x
    bcc :+
    inc heapStats+2,x
:   sec                     ; Is the peak below it?
    lda heapStats+HS_PEAK,x
    sbc heapStats,x
    lda heapStats+HS_PEAK+1,x
    sbc heapStats+1,x
    lda heapStats+HS_PEAK+2,x
    sbc heapStats+2,x
    bcs DN
    ldy #3                  ; hsSpan's 3 bytes, or hsUsed's and hsBlocks' 5
    cpx #0
    bne :+
    ldy #5
:   lda heapStats,x
    sta heapStats+HS_PEAK,x
    inx
    dey
    bne :-
DN: rts
.endproc

; Subtracts the 16-bit value at intOp1 plus 2 (its MAT entry) from hsSpan.
; Changes A, X and statVal.
.proc subSpan
    clc
    lda intOp1
    adc #2
    sta statVal
    lda intOp1+1
    adc #0
    sta statVal+1
    ldx #hsSpan - heapStats
    ; Fall through
.endproc

; Subtracts statVal from the 3-byte statistic at heapStats+X. Changes A.
.proc subStat
    sec
    lda heapStats,x
    sbc statVal
    sta heapStats,x
    lda heapStats+1,x
    sbc statVal+1
    sta heapStats+1,x
    bcs :+
    dec heapStats+2,x
:   rts
.endproc

; Sets heapBottom and heapTop for the bank in bankIndex. The carry is set if
; bankIndex is past the last bank, and they are not changed.
.proc loadBank
    lda bankIndex
    cmp #NUM_BANKS
    bcs DN
    asl a
    asl a
    asl a
    tax
    ldy #0
:   lda memBanks,x
    sta heapBottom,y
    inx
    iny
    cpy #8
    bne :-
    clc
DN: rts
.endproc

; Starts a walk of the MAT: ptr1 is the first entry (the heap top) and tmp1
; the address of its block (the heap bottom).
.proc startWalk
    ldq heapBottom
    stq tmp1
    ldq heapTop
    stq ptr1
    rts
.endproc

; Writes a terminating entry (two $00 bytes) at ptr1 and falls into
; saveMatEnd.
.proc endMatHere
    lda #0
    taz
    nop
    sta (ptr1),z
    inz
    nop
    sta (ptr1),z
    ; Fall through to saveMatEnd
.endproc

; Stores ptr1 as the current bank's terminating MAT entry.
.proc saveMatEnd
    lda bankIndex
    asl a
    tax
    lda ptr1
    sta matEnd,x
    lda ptr1+1
    sta matEnd+1,x
    rts
.endproc

; Loads the current bank's end. ptr1 is its terminating MAT entry and tmp1 the
; address just past its last block. heapBottom and heapTop must be set.
.proc loadMatEnd
    jsr startWalk           ; For the upper bytes, which are the bank's
    lda bankIndex
    asl a
    tax
    lda matEnd,x
    sta ptr1
    lda matEnd+1,x
    sta ptr1+1
    lda endAddr,x
    sta tmp1
    lda endAddr+1,x
    sta tmp2
    rts
.endproc

; Sets bankOff (and A) to bankIndex * 64. bankIndex must be 3 or less.
.proc setBankOff
    lda bankIndex
    lsr a                   ; Rotate bits 1 and 0 into bits 7 and 6
    ror a
    ror a
    sta bankOff
    rts
.endproc

; Resets the current bank's caches for an empty MAT, except matEnd. Sets
; bankOff. heapBottom must be set.
.proc resetBankCaches
    jsr setBankOff
    tax
    ldy #BUCKETS
    lda #0
:   sta freeCntLo,x
    sta freeCntHi,x
    inx
    dey
    bne :-
    ldx bankIndex
    sta ckptCount,x
    ; endAddr is the heap bottom
    txa
    asl a
    tax
    lda heapBottom
    sta endAddr,x
    lda heapBottom+1
    sta endAddr+1,x
    rts
.endproc

; Adds one to the count of free entries for the size whose low byte is in A.
; bankOff must be set.
.proc incFreeCount
    and #BUCKETS-1
    clc
    adc bankOff
    tax
    inc freeCntLo,x
    bne :+
    inc freeCntHi,x
:   rts
.endproc

; Subtracts one from the count of free entries for the size whose low byte is
; in A. bankOff must be set.
.proc decFreeCount
    and #BUCKETS-1
    clc
    adc bankOff
    tax
    lda freeCntLo,x
    bne :+
    dec freeCntHi,x
:   dec freeCntLo,x
    rts
.endproc

; This routine returns the top of the memory heap MAT for a given bank.
; The bank number is passed in A and the address of the MAT is returned in Q.
; It also sets heapBottom and heapTop for the bank so a caller walking the
; MAT can work out the address of each block.
;
; Bank numbers start at 0.
;
; If a bank number is out of range, NULL is returned.
.proc getMemHeapForBank
    sta bankIndex
    jsr loadBank
    bcs retNull
    ldq heapTop
    rts
.endproc

; Returns NULL in Q
.proc retNull
    lda #0
    tax
    tay
    taz
    rts
.endproc

; This routine sets heapBottom and heapTop for the address
; passed in Q. It looks through the memBanks list to find
; the bank containing the address.
;
; The carry is clear on return if a bank was found. It is set if the
; address is above the top of the last bank.
.proc setHeapForAddress
    stq intOp1              ; Store the address in intOp1/intOp2

    lda #0
    sta bankIndex

    ; Loop through the banks
L1: jsr loadBank
    bcs DN                  ; Past the last bank
    ldq heapTop
    stq intOp32
    jsr ltUint32            ; Is address < heapTop?
    bne L2                  ; Branch if so

    inc bankIndex
    bra L1

L2: clc
DN: rts
.endproc

; Sets the first bank's caches for the one entry clearMemHeap keeps. ptr1 is
; the entry after it, which clearMemHeap made the terminating entry.
.proc keepFirstEntry
    ldz #2
    nop
    lda (ptr1),z
    sta intOp1
    inz
    nop
    lda (ptr1),z
    sta intOp1+1
    ora intOp1
    bne Kept

    ; There is no first entry. The MAT is empty and ends at the heap top,
    ; two bytes above ptr1.
    inw ptr1
    inw ptr1
    jmp saveMatEnd

    ; The first block ends at the heap bottom plus its size
Kept:
    clc
    lda endAddr
    adc intOp1
    sta endAddr
    lda intOp1+1
    and #$7f
    adc endAddr+1
    sta endAddr+1

    ; Checkpoint 0 is the first entry, at the heap bottom
    lda heapBottom
    sta ckptLo
    lda heapBottom+1
    sta ckptHi
    lda #1
    sta ckptCount

    ; The statistics are the entry's alone (clearMemHeap zeroed them)
    lda intOp1+1
    and #$7f
    tax
    lda intOp1
    clc
    adc #2
    sta hsSpan
    txa
    adc #0
    sta hsSpan+1
    lda intOp1+1
    bpl :+
    stx hsUsed+1
    lda intOp1
    sta hsUsed
    inc hsBlocks

    ; Count the entry if it is free
:   lda intOp1+1
    bmi :+
    lda intOp1
    jmp incFreeCount
:   rts
.endproc

; Size to allocate in A/X
; If allocation fails, a runtime error is triggered. A size of $8000 or
; more always fails. A size of zero allocates one byte.
; Pointer to memory returned in Q
.proc heapAlloc
    sta allocSize
    stx allocSize+1

    ; A MAT entry holds a size of up to $7fff. The high bit is the
    ; "allocated" flag, so a larger request can never be satisfied.
    txa
    bmi OOM

    ; A size of zero would make an entry of $00 $80, which is a spare
    ; entry. Allocate one byte instead so the block has an address of
    ; its own.
    ora allocSize
    bne :+
    inc allocSize

:   lda #0
    sta triedDefrag

    ; Start at the first bank
    sta bankIndex

L1: jsr loadBank
    bcc L2

    ; Out of memory. Try once to merge free blocks so they can be split.
    lda triedDefrag
    bne OOM
    inc triedDefrag
    jsr defragHeap
    jsr rebuildCheckpoints
    lda #1
    sta splitMode
    lda #0
    sta bankIndex
    bra L1
OOM:
    lda #rteOutOfMemory
    jmp runtimeError

L2: jsr heapAllocBank
    jsr isQZero
    bne L3

    ; heapAllocBank returned null.
    ; Move to the next bank and try again.
    inc bankIndex
    bra L1

L3: stq qSave
    jsr countAlloc
.ifdef __DEBUG__
    jsr verifyHeap
.endif
    ldq qSave
    rts
.endproc

; Adds the block heapAlloc allocated (allocSize) to the statistics and
; raises the peaks to them
.proc countAlloc
    inc hsBlocks
    bne :+
    inc hsBlocks+1
:   lda allocSize
    sta statVal
    lda allocSize+1
    sta statVal+1
    ldx #hsUsed - heapStats
    clc
    jmp addStat
.endproc

.proc heapAllocBank
    ; Algorithm:
    ;   Walk the MAT from the first entry. tmp1 holds the address of the
    ;   block the current entry describes, which is the heap bottom plus the
    ;   sizes of all the entries before it.
    ;   If a free entry has exactly the requested size, reuse it.
    ;   At the end of the MAT, add a new entry and a new block after the
    ;   last block.

    ;   If there is no free entry of the requested size, the walk would end
    ;   at the end of the MAT, so go straight there (see freeCntLo).
    ;
    ;   This walk was most of the compiler's run time, so it is inlined and
    ;   does 16-bit math on ptr1 and tmp1. The upper two bytes never change
    ;   because a bank's heap and MAT lie inside one 64k bank (see memBanks).

    jsr setBankOff
    lda splitMode
    bne Walk                ; The caches are not kept after a defrag
    lda allocSize
    and #BUCKETS-1
    clc
    adc bankOff
    tax
    lda freeCntLo,x
    ora freeCntHi,x
    bne Walk                ; A free entry might fit exactly

    ; Add a new entry. ptr1 is the terminating entry and tmp1 the address
    ; just past the last block.
    jsr loadMatEnd
    lbra NewEntry

Walk:
    jsr startWalk

L1: ldz #1
    nop
    lda (ptr1),z            ; High byte of the entry
    bmi Used                ; Branch if allocated (or a spare entry)
    sta intOp1+1
    dez
    nop
    lda (ptr1),z            ; Low byte of the entry
    sta intOp1
    ora intOp1+1
    lbeq NewEntry           ; Reached the end of the MAT
    lda intOp1
    cmp allocSize
    bne NotExact
    lda intOp1+1
    cmp allocSize+1
    bne NotExact
    jmp Reuse

    ; Add the size of the free entry in intOp1 to the block address
L2: clc
    lda tmp1
    adc intOp1
    sta tmp1
    lda tmp2
    adc intOp1+1
    sta tmp2
    bra Next

    ; Add the size of the allocated entry to the block address. A has the
    ; entry's high byte and Z is 1.
Used:
    and #$7f
    tax
    dez
    nop
    lda (ptr1),z
    clc
    adc tmp1
    sta tmp1
    txa
    adc tmp2
    sta tmp2

    ; Move ptr1 to the next MAT entry
Next:
    sec
    lda ptr1
    sbc #2
    sta ptr1
    bcs L1
    dec ptr1+1
    bra L1

; The free block is not the exact size. After the heap has been defragmented a
; larger free block can be split if it is followed by a spare entry (see
; defragHeap) to hold the remainder.
NotExact:
    lda splitMode
    beq L2
    sec
    lda intOp1
    sbc allocSize
    sta intOp2
    lda intOp1+1
    sbc allocSize+1
    sta intOp2+1
    bcc L2                  ; Smaller than the request
    ; ptr2 = the next MAT entry
    ldq ptr1
    stq ptr2
    dew ptr2
    dew ptr2
    ldz #0
    nop
    lda (ptr2),z
    bne L2
    inz
    nop
    lda (ptr2),z
    cmp #$80
    bne L2
    ; The next entry is a spare. It becomes the free remainder.
    ldz #0
    lda intOp2
    nop
    sta (ptr2),z
    inz
    lda intOp2+1
    nop
    sta (ptr2),z
    ; This entry becomes the allocated block.
    ldz #0
    lda allocSize
    nop
    sta (ptr1),z
    inz
    lda allocSize+1
    ora #$80
    nop
    sta (ptr1),z
    jsr splitCheckpoint
    bra ZeroStart


Reuse:

    ; Reuse this free block. Only an exact size is reused. Reusing a larger
    ; block (best fit) makes the compiler crash in icodetest test 16 for
    ; reasons not yet understood. Something depends on where blocks land.
    ora #$80
    ldz #1
    nop
    sta (ptr1),z
    lda allocSize
    jsr decFreeCount

    ; Callers expect new memory to be zeroed, which is true of fresh heap
    ; but not of a block that has been used before. Clear it. The block lies
    ; inside the bank, so memFill's 16-bit pointer is enough.
ZeroStart:
    ldq tmp1
    stq ptr1
    lda #0
    ldx allocSize
    ldy allocSize+1
    jsr memFill
    ldq tmp1
    rts

NewEntry:
    ; ptr1 is the terminating entry and tmp1 is the end of the last block.
    ; The new block ends at tmp1 + allocSize. If that carries out of 16
    ; bits it is past the bank, and so past the MAT.
    clc
    lda tmp1
    adc allocSize
    sta intOp1
    lda tmp2
    adc allocSize+1
    sta intOp1+1
    bcs Full

    ; The new block must end at or below the new terminating entry at
    ; ptr1 - 2: ptr1 - end >= 2.
    sec
    lda ptr1
    sbc intOp1
    tax
    lda ptr1+1
    sbc intOp1+1
    bcc Full
    bne Fits
    cpx #2
    bcs Fits
Full:
    ; Not enough space. Return null.
    jmp retNull

Fits:
    ldz #0
    lda allocSize
    nop
    sta (ptr1),z            ; Store the size in the new entry
    inz
    lda allocSize+1
    ora #$80                ; Set the "allocated" bit
    nop
    sta (ptr1),z
    jsr addSpan

    ; The bank now ends after the new block
    lda bankIndex
    asl a
    tax
    lda intOp1
    sta endAddr,x
    lda intOp1+1
    sta endAddr+1,x
    jsr addCheckpoint

    ; Write the new terminating entry
    jsr incMATPtr
    jsr endMatHere

    ; Fresh heap is not necessarily zero. The block may be where freed blocks
    ; were trimmed from the end of the MAT earlier, so clear it.
    bra ZeroStart
.endproc

; Records a checkpoint for a MAT entry if it is the next one due. ptr1 is the
; entry and tmp1 is the address of its block. bankOff must be set.
.proc addCheckpoint
    ; The entry's offset from the heap top. A checkpoint is due at every
    ; CKPT_SPACING entries (256 bytes), and its number is the offset / 256.
    sec
    lda heapTop
    sbc ptr1
    bne DN                  ; Not a multiple of 256 bytes
    lda heapTop+1
    sbc ptr1+1
    cmp #CKPT_MAX
    bcs DN
    ldx bankIndex
    cmp ckptCount,x
    bne DN                  ; Only the next checkpoint in line is recorded
    inc ckptCount,x
    clc
    adc bankOff
    tax
    lda tmp1
    sta ckptLo,x
    lda tmp2
    sta ckptHi,x
DN: rts
.endproc

; After a split, the spare entry at ptr2 holds the free remainder and its block
; starts at tmp1 + allocSize. Updates the entry's checkpoint if it has one.
; bankOff must be set.
.proc splitCheckpoint
    sec
    lda heapTop
    sbc ptr2
    bne DN                  ; Not a multiple of 256 bytes: no checkpoint
    lda heapTop+1
    sbc ptr2+1
    ldx bankIndex
    cmp ckptCount,x
    bcs DN                  ; Not a valid checkpoint
    clc
    adc bankOff
    tax
    clc
    lda tmp1
    adc allocSize
    sta ckptLo,x
    lda tmp2
    adc allocSize+1
    sta ckptHi,x
DN: rts
.endproc

; Rebuilds every bank's checkpoints from its MAT. defragHeap changes the
; addresses of the spare entries it makes.
.proc rebuildCheckpoints
    lda #0
    sta bankIndex
B1: jsr loadBank
    bcc :+
    rts
:   jsr setBankOff
    ldx bankIndex
    lda #0
    sta ckptCount,x
    jsr startWalk

    ; The entries are visited in order, so each checkpoint that is due is the
    ; next one in line (see addCheckpoint).
W:  jsr readEntry
    beq DN                  ; The terminating entry
    jsr addCheckpoint

    clc                     ; Add the entry's size to the block address
    lda intOp1
    adc tmp1
    sta tmp1
    lda intOp1+1
    and #$7f
    adc tmp2
    sta tmp2
    jsr incMATPtr
    bra W

DN: inc bankIndex
    bra B1
.endproc

; Finds the MAT entry for the block whose address is in ptr2. bankIndex,
; bankOff, heapTop and heapBottom must be set for its bank.
;
; On exit the carry is clear if it was found. ptr1 is then the entry, A its
; low byte and X its high byte. The carry is set if it was not found.
.proc findEntry
    jsr startWalk
    ; The walk does 16-bit math on ptr1 and tmp1, like heapAllocBank's. Every
    ; block in the bank has the bank's upper two address bytes, so a pointer
    ; with different ones is not a block.
    lda ptr2+2
    cmp tmp3
    bne NF                  ; Not found
    lda ptr2+3
    cmp tmp4
    bne NF

    ; Start at the last checkpoint at or below the address
    ldx bankIndex
    ldy ckptCount,x
    beq L1
C1: dey
    tya
    clc
    adc bankOff
    tax
    lda ckptHi,x
    cmp ptr2+1
    bcc CF                  ; Checkpoint < address
    bne CN                  ; Checkpoint > address
    lda ckptLo,x
    cmp ptr2
    bcc CF
    beq CF
CN: cpy #0
    bne C1
    bra L1                  ; Start at the first entry

    ; Start at checkpoint Y. Its entry is Y * 256 bytes below the heap top.
CF: lda ckptLo,x
    sta tmp1
    lda ckptHi,x
    sta tmp2
    sty intOp1
    sec
    lda ptr1+1
    sbc intOp1
    sta ptr1+1

L1: ldz #1
    nop
    lda (ptr1),z            ; High byte of the entry
    tax
    dez
    nop
    lda (ptr1),z            ; Low byte of the entry
    bne HF
    cpx #0
    beq NF                  ; End of the MAT. Not found.
    cpx #$80
    beq Next                ; Spare entry (zero size). Skip it.
HF: ldy tmp1                ; Compare this block's address to ptr2
    cpy ptr2
    bne L2
    ldy tmp2
    cpy ptr2+1
    bne L2
    clc                     ; Found it
    rts
L2: clc                     ; Add the entry's size to the block address
    adc tmp1
    sta tmp1
    txa
    and #$7f
    adc tmp2
    sta tmp2
Next:
    sec                     ; Move to the next MAT entry
    lda ptr1
    sbc #2
    sta ptr1
    bcs L1
    dec ptr1+1
    bra L1
NF: sec
    rts
.endproc

; Reads the MAT entry at ptr1 into intOp1. The size is in the low 15 bits
; and the "allocated" flag is bit 7 of intOp1+1. The Z flag is set if the
; entry is all zeros (the end of the MAT).
.proc readEntry
    ldz #0
    nop
    lda (ptr1),z
    sta intOp1
    inz
    nop
    lda (ptr1),z
    sta intOp1+1
    ora intOp1
    rts
.endproc

; Moves ptr1 to the next MAT entry. The MAT lies inside one 64k bank, so only
; the low 16 bits change.
.proc incMATPtr
    dew ptr1
    dew ptr1
    rts
.endproc

; Free a block of memory from the heap
; Q contains the pointer to the memory block
.proc heapFree
    ; Algorithm:
    ;   Find the block's MAT entry (findEntry) and clear the high bit of its
    ;   second byte. Then trim free entries from the end of the MAT.
    ;
    ;   ptr1 - the block's MAT entry
    ;   ptr2 - the memory block to free

    ; Initialization
    jsr isQZero
    bne :+
    rts
:   stq ptr2            ; Save the memory block ptr in ptr2
.ifdef __DEBUG__
    jsr rtPushQ
    ldq ptr2
    jsr isHeapAllocated
    bne :+
    jsr rtPopQ
    ldz #$22
    brk
:   jsr rtPopQ
    stq ptr2
.endif ; end of ifdef __DEBUG__
    jsr setHeapForAddress   ; Q is still the block
    bcc :+
    rts                 ; Above the last bank. Not a heap address.
:   jsr setBankOff
    jsr findEntry
    bcs L4              ; Not found
    tay                 ; The entry's low byte
    txa
    bpl L4              ; Already free. Only a build without checks gets here.
    and #$7f            ; Mark it free
    ldz #1
    nop
    sta (ptr1),z
    jsr countFree
.ifdef __DEBUG__
    pha                 ; the block's size
    phy
.endif
    tya
    jsr incFreeCount
.ifdef __DEBUG__
    ; Fill the block, so code that reads it after freeing it gets $DD at
    ; once, whatever the heap's layout, rather than the old bytes. A block
    ; is inside one 64k bank, as memFill needs.
    ldq ptr2
    stq ptr1
    plx
    ply
    lda #$DD
    jsr memFill
.endif
L4: jsr trimFreeBlocks
.ifdef __DEBUG__
    jsr verifyHeap
.endif
    rts
.endproc

; Takes a freed block out of the statistics. Its size is in Y (low) and A
; (high). Keeps A and Y.
.proc countFree
    sty statVal
    sta statVal+1
    ldx #hsUsed - heapStats
    jsr subStat
    lda hsBlocks
    bne :+
    dec hsBlocks+1
:   dec hsBlocks
    lda statVal+1
    rts
.endproc

; This routine trims free blocks from the end of the MAT.
; It starts by going to the last entry in the MAT and writing
; zeros to each free entry until it reaches an allocated entry
; or the start of the MAT.
;
; This is called after each free to help reduce fragmentation.
;
; bankIndex, bankOff, heapTop and heapBottom must be set for the bank (heapFree
; sets them).
.proc trimFreeBlocks
    jsr loadMatEnd          ; ptr1 is the terminating entry

    ; ptr1 is the terminating entry. Is it also the first entry? The upper
    ; bytes are the same (see memBanks).
T2: lda ptr1
    cmp heapTop
    bne T3
    lda ptr1+1
    cmp heapTop+1
    beq TD                  ; The MAT is empty

    ; Look at the entry before the terminating one (two bytes higher)
T3: inw ptr1
    inw ptr1
    jsr readEntry
    lda intOp1+1
    bpl TF
    eor #$80                ; Allocated, unless it is a spare entry ($00 $80)
    ora intOp1
    bne T9
    sta intOp1+1            ; A spare entry has no size
    bra TS

    ; A free entry. It no longer counts, and the bank ends before its block.
TF: lda intOp1
    jsr decFreeCount
    lda bankIndex
    asl a
    tax
    sec
    lda endAddr,x
    sbc intOp1
    sta endAddr,x
    lda endAddr+1,x
    sbc intOp1+1
    sta endAddr+1,x

    ; Zero it so it becomes the new terminating entry. Neither it nor its
    ; block is in the span any longer.
TS: jsr subSpan
    jsr endMatHere
    bra T2

    ; ptr1 is the last allocated entry. The terminating entry follows it.
T9: jsr incMATPtr

    ; ptr1 is the terminating entry
TD: jsr saveMatEnd

    ; Drop the checkpoints of entries that were trimmed. The MAT now has
    ; (heapTop - ptr1) / 2 entries, so ceil(that / CKPT_SPACING) checkpoints
    ; can be valid: (heapTop - ptr1 + 255) / 256.
    sec
    lda heapTop
    sbc ptr1
    tay
    lda heapTop+1
    sbc ptr1+1
    cpy #0
    beq :+
    inc a                   ; Round up
    beq DN                  ; Far more than CKPT_MAX
:   ldx bankIndex
    cmp ckptCount,x
    bcs DN
    sta ckptCount,x
DN: rts
.endproc

; This routine merges runs of adjacent free blocks. It is called when the heap
; is full. The first free entry in a run takes the total size and every other
; free entry in the run becomes a spare entry (size zero, allocated bit set).
; A spare entry never changes the address of the blocks after it. heapAllocBank
; uses the spare entries to hold the remainder when it splits a larger free
; block, and heapFree and trimFreeBlocks ignore them.
.proc defragHeap
    lda #0
    sta bankIndex

D1: jsr loadBank
    bcc :+
    rts                     ; No more banks

:   ldq heapTop
    stq ptr1
    lda #0
    sta runActive

D3: jsr readEntry
    beq DEnd                ; End of the MAT
    lda intOp1+1
    bmi D5                  ; Allocated or spare
    lda runActive
    bne D4

    ; Start a new run at this entry
StartRun:
    lda #1
    sta runActive
    ldq ptr1
    stq ptr2
    lda intOp1
    sta runSize
    lda intOp1+1
    sta runSize+1
    bra Next

    ; Add this free entry to the run if the total still fits in 15 bits
D4: clc
    lda runSize
    adc intOp1
    tax
    lda runSize+1
    adc intOp1+1
    bmi Over
    sta runSize+1
    stx runSize
    ldz #0
    lda #0
    nop
    sta (ptr1),z
    inz
    lda #$80
    nop
    sta (ptr1),z
    bra Next
Over:
    jsr closeRun
    bra StartRun

    ; Allocated entries end a run. Spare entries ($00 $80) do not. A is the
    ; entry's high byte.
D5: eor #$80
    ora intOp1
    beq Next
    jsr closeRun

Next:
    jsr incMATPtr
    bra D3

DEnd:
    jsr closeRun
    inc bankIndex
    bra D1
.endproc

; Writes the size of the run being merged into its first entry (at ptr2).
.proc closeRun
    lda runActive
    beq :+
    ldz #0
    lda runSize
    nop
    sta (ptr2),z
    inz
    lda runSize+1
    nop
    sta (ptr2),z
    lda #0
    sta runActive
:   rts
.endproc


.ifdef __DEBUG__
; This routine checks the memory allocation table and determines if
; a block of memory is allocated or not.
; The address of the memory is passed in Q.
;
; On exit: The Z flag is set if the block is not allocated.
.proc isHeapAllocated
    jsr isQZero
    beq NA

    ; Pointer to block in ptr2
    stq ptr2
    jsr setHeapForAddress
    bcs NA                  ; Above the last bank: not allocated

    jsr setBankOff
    jsr findEntry
    bcs NA                  ; Not a block: not allocated

    ; Found the block. Is it allocated?
    txa
    and #$80
    rts

NA: lda #0
    rts
.endproc

; Checks the current bank's caches against a walk of its MAT, and executes BRK
; with $23 in Z if they differ. bankIndex, bankOff, heapTop and heapBottom
; must be set for the bank.
.proc verifyHeap
    ldx #BUCKETS-1
    lda #0
:   sta vTally,x
    dex
    bpl :-
    sta vEntries
    sta vEntries+1
    jsr startWalk

    ; Is entry vEntries due a checkpoint? If its checkpoint is valid, it must
    ; hold the entry's address.
L1: lda vEntries
    and #CKPT_SPACING-1
    bne L2
    lda vEntries+1          ; The checkpoint number is vEntries / 128
    sta intOp1
    lda vEntries
    asl a
    rol intOp1
    lda intOp1
    ldx bankIndex
    cmp ckptCount,x
    bcs L2                  ; Not a valid checkpoint
    clc
    adc bankOff
    tax
    lda ckptLo,x
    cmp tmp1
    bne :+
    lda ckptHi,x
    cmp tmp2
    beq L2
:   jmp Fail

L2: ldz #1
    nop
    lda (ptr1),z            ; High byte of the entry
    tax
    dez
    nop
    lda (ptr1),z            ; Low byte of the entry
    sta intOp1
    bne :+
    cpx #0
    beq End                 ; The terminating entry
:   txa
    bmi :+                  ; Allocated or spare
    lda intOp1              ; A free entry. Tally its bucket.
    and #BUCKETS-1
    tay
    lda vTally,y
    inc a
    sta vTally,y
:   clc                     ; Add the entry's size to the block address
    lda intOp1
    adc tmp1
    sta tmp1
    txa
    and #$7f
    adc tmp2
    sta tmp2
    jsr incMATPtr
    inc vEntries
    bne L1
    inc vEntries+1
    bra L1

    ; ptr1 must be matEnd and tmp1 must be endAddr
End:
    lda bankIndex
    asl a
    tax
    lda matEnd,x
    cmp ptr1
    bne Fail
    lda matEnd+1,x
    cmp ptr1+1
    bne Fail
    lda endAddr,x
    cmp tmp1
    bne Fail
    lda endAddr+1,x
    cmp tmp2
    bne Fail

    ; The free counts must match the tally (the low bytes). They are not kept
    ; after a defrag.
    lda splitMode
    bne CK
    ldy #BUCKETS-1
:   tya
    clc
    adc bankOff
    tax
    lda freeCntLo,x
    cmp vTally,y
    bne Fail
    dey
    bpl :-
CK:

    ; There must be a checkpoint for each entry at a multiple of CKPT_SPACING,
    ; up to CKPT_MAX: min(CKPT_MAX, (vEntries + 127) / 128)
    clc
    lda vEntries
    adc #CKPT_SPACING-1
    sta intOp1
    lda vEntries+1
    adc #0
    sta intOp1+1
    lda intOp1
    asl a
    rol intOp1+1
    lda intOp1+1
    cmp #CKPT_MAX
    bcc :+
    lda #CKPT_MAX
:   ldx bankIndex
    cmp ckptCount,x
    bne Fail
    rts

Fail:
    ldz #$23
    brk
.endproc
.endif ; end of ifdef __DEBUG__
