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

; heapFree's merge (mergeFree)
runSize: .res 2             ; the merged run's size
runStart: .res 2            ; its first entry
runAddr: .res 2             ; its block's address
runLast: .res 2             ; its last entry

; heapAllocBank's walk
seenFree: .res 1            ; the walk has passed a free entry
maxSeen: .res 2             ; the largest free entry it has passed
matSave: .res 2             ; the entry being split, while the MAT moves

NUM_BANKS = 3

; Each bank has caches that save walking the MAT. They describe the MAT
; exactly, so blocks land where a full walk would put them. initMemHeap and
; clearMemHeap reset them and heapAllocBank, heapFree and trimFreeBlocks keep
; them up to date. A debug build checks them after every allocation and free
; (verifyHeap). All but ckptCount hold the low 16 bits of an address or a
; size; the upper bytes are the bank's (see memBanks).

; The address of each bank's terminating MAT entry
matEnd: .res NUM_BANKS * 2

; The address just past each bank's last block
endAddr: .res NUM_BANKS * 2

; Where heapAllocBank starts its walk in each bank: an entry at or before the
; bank's first free entry, or the terminating entry, and its block's address
hintPtr: .res NUM_BANKS * 2
hintAddr: .res NUM_BANKS * 2

; At least the size of each bank's largest free block. A larger request skips
; the walk. A walk that finds no block large enough sets it to the largest it
; passed, which is then exact.
maxFree: .res NUM_BANKS * 2

; Checkpoints so heapFree can start its walk near the block. Checkpoint i is
; the low 16 bits of the address of MAT entry i * CKPT_SPACING. ckptCount is
; the number of valid checkpoints in each bank: one for each existing entry
; at a multiple of CKPT_SPACING, up to CKPT_MAX.
CKPT_SPACING = 128
CKPT_MAX = 32
ckptCount: .res NUM_BANKS
ckptLo: .res NUM_BANKS * CKPT_MAX
ckptHi: .res NUM_BANKS * CKPT_MAX

; bankIndex * 64, the offset of the current bank in ckptLo/Hi (see
; setBankOff)
bankOff: .res 1
.assert CKPT_MAX = 32, error, "setBankOff multiplies by 32"
.assert NUM_BANKS * CKPT_MAX <= 256, error, "ckptLo is indexed by X"
.assert CKPT_SPACING = 128, error, "checkpoint math assumes 256-byte spacing"

; A split that would need a new MAT entry (see insertEntry) for a remainder
; smaller than this gives the caller the whole block instead
MIN_SPLIT = 4

; The kinds of MAT entry entryKind gives
KIND_FREE = 0
KIND_SPARE = 1
KIND_STOP = 2               ; allocated, or the terminating entry

; The heap's statistics (HEAPSTATS in heapstats.inc), for measuring what a
; compile needs (plans/compilermem.md). heapAlloc, heapFree and
; trimFreeBlocks keep them, clearMemHeap resets them and resetHeapPeak
; starts the peaks again from the current values. The span is the bytes the
; banks can no longer give a new entry: each bank's blocks up to its last,
; free or not, and its MAT, terminator not counted. It only grows when an
; entry is added (heapAllocBank) and only shrinks when entries are trimmed.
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
vEntries: .res 2            ; verifyHeap: entries walked
vHint: .res 1               ; it has passed the hint
vPrev: .res 1               ; the last entry not a spare was free
vPrevSz: .res 2             ; and its size
.endif

.data

; Each bank's heap and MAT lie inside one 64k bank. The MAT walks in
; heapAllocBank and heapFree rely on this: they do 16-bit math on the MAT
; pointer and the block address and leave the upper two bytes alone.
BANK1_BOTTOM = $12000
; Bank 1 ends below $1F700, the page the MEGA65 book's Chip RAM map
; reserves (BASIC's arrays and strings, free to machine code, end at
; $1F6FF). $10000-$11FFF is the DOS's.
BANK1_TOP = $1f6fa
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
; The end of the MAT is signaled by two $00 bytes. A spare entry ($00 $80) has
; no block: it is left where heapFree merged blocks, and heapAllocBank splits
; a block into the spare after it.
;
; heapAllocBank takes the first free block large enough (first fit) and
; splits it, so the rest stays free. If there is none, a new block goes after
; the last block, with a new entry at the end of the MAT. heapFree merges the
; freed block with the free blocks on either side, so two free blocks are
; never next to each other (unless together they are $8000 bytes or more),
; and trims free blocks from the end of the MAT (trimFreeBlocks).
;
; The heap once took only a free block of exactly the requested size, with a
; note that best fit crashed the compiler in icodetest test 16. Its cause was
; never found. Since then three reads of freed blocks have been fixed (see
; heapFree's fill of freed blocks in a debug build), and icodetest passes
; with this allocator.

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

; Stores ptr1 as the current bank's terminating MAT entry. Sets X to
; bankIndex * 2.
.proc saveMatEnd
    jsr bankX
    lda ptr1
    sta matEnd,x
    lda ptr1+1
    sta matEnd+1,x
    rts
.endproc

; Sets X (and A) to bankIndex * 2, the offset of the current bank in the
; two-byte caches
.proc bankX
    lda bankIndex
    asl a
    tax
    rts
.endproc

; Loads the current bank's end. ptr1 is its terminating MAT entry and tmp1 the
; address just past its last block. heapBottom and heapTop must be set.
.proc loadMatEnd
    jsr startWalk           ; For the upper bytes, which are the bank's
    jsr bankX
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

; Makes the MAT entry at ptr1, whose block is at tmp1, the current bank's
; hint (where heapAllocBank starts its walk). Changes A and X.
.proc setHint
    jsr bankX
    lda ptr1
    sta hintPtr,x
    lda ptr1+1
    sta hintPtr+1,x
    lda tmp1
    sta hintAddr,x
    lda tmp2
    sta hintAddr+1,x
    rts
.endproc

; Sets bankOff (and A) to bankIndex * CKPT_MAX
.proc setBankOff
    lda bankIndex
    asl a
    asl a
    asl a
    asl a
    asl a
    sta bankOff
    rts
.endproc

; Resets the current bank's caches for an empty MAT, except matEnd. heapTop
; and heapBottom must be set.
.proc resetBankCaches
    ldx bankIndex
    lda #0
    sta ckptCount,x
    jsr bankX
    lda #0
    sta maxFree,x
    sta maxFree+1,x
    ; The bank ends at the heap bottom, and the walk starts at the first entry
    lda heapBottom
    sta endAddr,x
    sta hintAddr,x
    lda heapBottom+1
    sta endAddr+1,x
    sta hintAddr+1,x
    lda heapTop
    sta hintPtr,x
    lda heapTop+1
    sta hintPtr+1,x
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
    rts

    ; A free entry is the largest free block
:   lda intOp1
    sta maxFree
    lda intOp1+1
    sta maxFree+1
    rts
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

    ; Start at the first bank
:   lda #0
    sta bankIndex

L1: jsr loadBank
    bcc L2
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

; Allocates allocSize bytes in the current bank. Returns the block in Q, or
; null if the bank has no room for it. A block larger than the request can be
; given whole, and allocSize is then its size.
.proc heapAllocBank
    ; Algorithm:
    ;   Walk the MAT from the bank's hint. tmp1 holds the address of the
    ;   block the current entry describes, which is the heap bottom plus the
    ;   sizes of all the entries before it.
    ;   Take the first free entry at least the requested size, and split it.
    ;   At the end of the MAT, add a new entry and a new block after the
    ;   last block.
    ;
    ;   If the request is larger than every free block (maxFree), the walk
    ;   would end at the end of the MAT, so go straight there.
    ;
    ;   This walk was most of the compiler's run time, so it is inlined and
    ;   does 16-bit math on ptr1 and tmp1. The upper two bytes never change
    ;   because a bank's heap and MAT lie inside one 64k bank (see memBanks).

    jsr setBankOff
    jsr bankX
    lda maxFree,x
    cmp allocSize
    lda maxFree+1,x
    sbc allocSize+1
    bcs Walk                ; A free block might be large enough

    ; Add a new entry. ptr1 is the terminating entry and tmp1 the address
    ; just past the last block.
    jsr loadMatEnd
    lbra NewEntry

Walk:
    jsr startWalk           ; For the upper bytes, which are the bank's
    jsr bankX
    lda hintPtr,x
    sta ptr1
    lda hintPtr+1,x
    sta ptr1+1
    lda hintAddr,x
    sta tmp1
    lda hintAddr+1,x
    sta tmp2
    lda #0
    sta seenFree
    sta maxSeen
    sta maxSeen+1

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
    beq NoFit               ; Reached the end of the MAT

    ; A free entry. The first one the walk passes is the bank's new hint.
    lda seenFree
    bne :+
    inc seenFree
    jsr setHint
:   lda intOp1
    cmp allocSize
    lda intOp1+1
    sbc allocSize+1
    lbcs Fit                ; At least the requested size

    ; Too small. Remember the largest.
    lda maxSeen
    cmp intOp1
    lda maxSeen+1
    sbc intOp1+1
    bcs :+
    lda intOp1
    sta maxSeen
    lda intOp1+1
    sta maxSeen+1

    ; Add the size of the free entry in intOp1 to the block address
:   clc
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

    ; No free block is large enough. The walk passed every free block, so
    ; the largest it saw is the bank's largest. If it saw none, the
    ; terminating entry is the hint.
NoFit:
    jsr bankX
    lda maxSeen
    sta maxFree,x
    lda maxSeen+1
    sta maxFree+1,x
    lda seenFree
    bne NewEntry
    jsr setHint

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
    jsr putEntry            ; The new entry, allocated
    jsr addSpan

    ; The bank now ends after the new block
    jsr bankX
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
    lbra ZeroStart

    ; The free entry at ptr1, of intOp1 bytes at tmp1, is large enough. What
    ; the request doesn't need (intOp2) stays free in the entry after it.
Fit:
    sec
    lda intOp1
    sbc allocSize
    sta intOp2
    lda intOp1+1
    sbc allocSize+1
    sta intOp2+1
    ora intOp2
    beq Take                ; Exactly the requested size

    ; Is the next entry a spare?
    ldq ptr1
    stq ptr2
    dew ptr2
    dew ptr2
    ldz #0
    nop
    lda (ptr2),z
    bne NoSpare
    inz
    nop
    lda (ptr2),z
    cmp #$80
    bne NoSpare

    ; The spare entry holds the rest. Its block moves to the end of the
    ; requested size.
    clc
    lda tmp1
    adc allocSize
    sta intOp1
    lda tmp2
    adc allocSize+1
    sta intOp1+1
    jsr setCheckpoint
    jsr putRemainder
    bra Split

    ; A new entry for the rest needs room for one more entry in the MAT, and
    ; a remainder worth an entry
NoSpare:
    lda intOp2+1
    bne :+
    lda intOp2
    cmp #MIN_SPLIT
    bcc Whole
:   jsr bankX
    sec
    lda matEnd,x
    sbc endAddr,x
    tay
    lda matEnd+1,x
    sbc endAddr+1,x
    bne Insert
    cpy #2
    bcs Insert

    ; The caller gets the whole block
Whole:
    lda intOp1
    sta allocSize
    lda intOp1+1
    sta allocSize+1
    bra Take

Insert:
    jsr insertEntry
    jsr putRemainder
    jsr insertCheckpoints
Split:
    jsr putEntry
    jsr mergeRest
    bra ZeroStart

    ; The entry at ptr1 is the block, allocated
Take:
    jsr putEntry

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
.endproc

; Writes allocSize, allocated, to the MAT entry at ptr1
.proc putEntry
    ldz #0
    lda allocSize
    nop
    sta (ptr1),z
    inz
    lda allocSize+1
    ora #$80
    nop
    sta (ptr1),z
    rts
.endproc

; The rest of a split block, intOp2 bytes in the entry after the block's at
; ptr1, can be next to a free block that was too large to merge with the
; whole one. Merges it with that block (mergeFree). tmp1 is the split
; block's address.
.proc mergeRest
    dew ptr1
    dew ptr1
    clc                     ; The rest is after the requested size
    lda tmp1
    adc allocSize
    sta runAddr
    lda tmp2
    adc allocSize+1
    sta runAddr+1
    lda intOp2
    sta runSize
    lda intOp2+1
    sta runSize+1
    jmp mergeFree
.endproc

; Writes intOp2, free, to the MAT entry at ptr2
.proc putRemainder
    ldz #0
    lda intOp2
    nop
    sta (ptr2),z
    inz
    lda intOp2+1
    nop
    sta (ptr2),z
    rts
.endproc

; Makes room for a MAT entry after the entry at ptr1 by moving the entries
; after it, and the terminating entry, down two bytes. ptr2 is then the new
; entry. The MAT and the span grow by an entry. heapAllocBank has checked
; that the MAT has room. Uses intOp1.
.proc insertEntry
    lda ptr1
    sta matSave
    lda ptr1+1
    sta matSave+1

    ; The bytes to move: from the terminating entry up to ptr1
    jsr bankX
    sec
    lda ptr1
    sbc matEnd,x
    sta intOp1
    lda ptr1+1
    sbc matEnd+1,x
    sta intOp1+1

    ; ptr1 is the first byte to move and ptr2 where it goes. The terminating
    ; entry moves to ptr2.
    ldq ptr1                ; For the upper bytes
    stq ptr2
    jsr bankX
    lda matEnd,x
    sta ptr1
    sec
    sbc #2
    sta ptr2
    sta matEnd,x
    lda matEnd+1,x
    sta ptr1+1
    sbc #0
    sta ptr2+1
    sta matEnd+1,x

    ; Move them, lowest first, as memFill fills: whole pages, then the rest
    ldz #0
    ldy intOp1+1
    beq R
P:  nop
    lda (ptr1),z
    nop
    sta (ptr2),z
    inz
    bne P
    inc ptr1+1
    inc ptr2+1
    dey
    bne P
R:  ldx intOp1
    beq D
:   nop
    lda (ptr1),z
    nop
    sta (ptr2),z
    inz
    dex
    bne :-

    ; ptr1 is the split entry again, and ptr2 the entry after it
D:  lda matSave
    sta ptr1
    sec
    sbc #2
    sta ptr2
    lda matSave+1
    sta ptr1+1
    sbc #0
    sta ptr2+1

    lda #0
    sta statVal
    sta statVal+1
    jmp addSpanVal          ; The new entry has no block yet
.endproc

; After insertEntry every entry after ptr1 is one further from the heap top,
; so each checkpoint after it names the entry that was before its own. That
; entry's block ends where the checkpoint's began, so the checkpoint moves
; back by the size of the entry it now names. If the MAT now reaches the next
; checkpoint, it is the last entry. Uses ptr2 and intOp1. bankOff must be
; set.
.proc insertCheckpoints
    ldq ptr1                ; For the upper bytes
    stq ptr2
    lda heapTop
    sta ptr2
    ldx bankIndex
    ldy ckptCount,x

    ; Checkpoint Y-1 down to the first after ptr1
L1: dey
    bmi New
    sec                     ; Checkpoint Y's entry is Y * 256 below the top
    tya
    sta intOp1
    lda heapTop+1
    sbc intOp1
    sta ptr2+1
    lda ptr2                ; Is it after ptr1 (lower)?
    cmp ptr1
    lda ptr2+1
    sbc ptr1+1
    bcs New                 ; No, and nor are the ones before it
    jsr entrySize
    tya
    clc
    adc bankOff
    tax
    sec
    lda ckptLo,x
    sbc intOp1
    sta ckptLo,x
    lda ckptHi,x
    sbc intOp1+1
    sta ckptHi,x
    bra L1

    ; Entry ckptCount * 128 is due a checkpoint if it is there now
New:
    ldx bankIndex
    lda ckptCount,x
    cmp #CKPT_MAX
    bcs DN
    sta intOp1
    sec
    lda heapTop+1
    sbc intOp1
    sta ptr2+1
    jsr bankX               ; Is it above the terminating entry?
    lda matEnd,x
    cmp ptr2
    lda matEnd+1,x
    sbc ptr2+1
    bcs DN                  ; No
    ; It is the last entry. Its block ends at the bank's end.
    jsr entrySize
    jsr bankX
    sec
    lda endAddr,x
    sbc intOp1
    sta intOp1
    lda endAddr+1,x
    sbc intOp1+1
    sta intOp1+1
    ldx bankIndex
    lda ckptCount,x
    inc ckptCount,x
    clc
    adc bankOff
    tax
    lda intOp1
    sta ckptLo,x
    lda intOp1+1
    sta ckptHi,x
DN: rts
.endproc

; Sets intOp1 to the size of the MAT entry at ptr2: 0 for a spare entry.
; Keeps X and Y.
.proc entrySize
    ldz #0
    nop
    lda (ptr2),z
    sta intOp1
    inz
    nop
    lda (ptr2),z
    and #$7f
    sta intOp1+1
    rts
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

; The block of the MAT entry at ptr2 is moving to intOp1 (a split or a
; merge). Moves the entry's checkpoint if it has one. bankOff must be set.
.proc setCheckpoint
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
    lda intOp1
    sta ckptLo,x
    lda intOp1+1
    sta ckptHi,x
DN: rts
.endproc

; Finds the MAT entry for the block whose address is in ptr2. bankIndex,
; bankOff, heapTop and heapBottom must be set for its bank.
;
; On exit the carry is clear if it was found. ptr1 is then the entry, A its
; low byte and X its high byte, and tmp1 the block's address. The carry is
; set if it was not found.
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
    ;   second byte. Merge it with the free blocks beside it (mergeFree).
    ;   Then trim free entries from the end of the MAT.
    ;
    ;   ptr1 - the block's MAT entry
    ;   ptr2 - the memory block to free

    ; Initialization
    jsr isQZero
    bne :+
    rts
:   stq ptr2            ; Save the memory block ptr in ptr2
.ifdef __DEBUG__
    ; isHeapAllocated keeps the block in ptr2, as the code below does
    jsr isHeapAllocated
    bne :+
    ldz #$22
    brk
:   ldq ptr2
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
    sta runSize+1
    sty runSize
    ldx tmp1                ; The block's address, from findEntry
    stx runAddr
    ldx tmp2
    stx runAddr+1
    jsr countFree
.ifdef __DEBUG__
    ; Fill the block, so code that reads it after freeing it gets $DD at
    ; once, whatever the heap's layout, rather than the old bytes. A block
    ; is inside one 64k bank, as memFill needs.
    lda ptr1
    pha
    lda ptr1+1
    pha
    ldq ptr2
    stq ptr1
    ldx runSize
    ldy runSize+1
    lda #$DD
    jsr memFill
    pla
    sta ptr1+1
    pla
    sta ptr1
.endif
    jsr mergeFree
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

; Merges the free entry at ptr1, of runSize bytes at runAddr, with a free entry
; after it and one before it, skipping spare entries. The first entry of the
; run takes the whole size, and every entry after it in the run becomes a
; spare entry, whose block is at the run's end. A run must stay below $8000
; bytes, so a neighbour that would take it past is left alone. Raises the
; bank's maxFree to the run and moves its hint back to the run.
;
; heapFree merges each free block, so a free block has no free neighbour to
; merge with but these two. bankOff must be set.
.proc mergeFree
    lda ptr1
    sta runStart
    sta runLast
    lda ptr1+1
    sta runStart+1
    sta runLast+1

    ; The entry after it
    ldq ptr1
    stq ptr2
F1: dew ptr2
    dew ptr2
    jsr entryKind
    beq F1                  ; A spare entry
    bcs Back                ; Allocated, or the terminating entry
    jsr addRun
    bcs Back
    lda ptr2
    sta runLast
    lda ptr2+1
    sta runLast+1

    ; The entry before it
Back:
    ldq ptr1
    stq ptr2
B1: lda ptr2
    cmp heapTop
    bne :+
    lda ptr2+1
    cmp heapTop+1
    beq W                   ; The first entry
:   inw ptr2
    inw ptr2
    jsr entryKind
    beq B1                  ; A spare entry
    bcs W                   ; Allocated
    jsr addRun
    bcs W
    lda ptr2
    sta runStart
    lda ptr2+1
    sta runStart+1
    sec                     ; Its block is just before the freed one
    lda runAddr
    sbc intOp1
    sta runAddr
    lda runAddr+1
    sbc intOp1+1
    sta runAddr+1

    ; The first entry takes the run's size
W:  lda runStart
    sta ptr2
    lda runStart+1
    sta ptr2+1
    ldz #0
    lda runSize
    nop
    sta (ptr2),z
    inz
    lda runSize+1
    nop
    sta (ptr2),z

    ; The rest become spare entries at the run's end
    clc
    lda runAddr
    adc runSize
    sta intOp1
    lda runAddr+1
    adc runSize+1
    sta intOp1+1
W1: lda ptr2
    cmp runLast
    bne :+
    lda ptr2+1
    cmp runLast+1
    beq DN
:   dew ptr2
    dew ptr2
    ldz #0
    lda #0
    nop
    sta (ptr2),z
    inz
    lda #$80
    nop
    sta (ptr2),z
    jsr setCheckpoint
    bra W1

    ; maxFree is at least the run
DN: jsr bankX
    lda maxFree,x
    cmp runSize
    lda maxFree+1,x
    sbc runSize+1
    bcs :+
    lda runSize
    sta maxFree,x
    lda runSize+1
    sta maxFree+1,x

    ; The hint is at or before the run
:   lda hintPtr,x
    cmp runStart
    lda hintPtr+1,x
    sbc runStart+1
    bcs :+
    lda runStart
    sta hintPtr,x
    lda runStart+1
    sta hintPtr+1,x
    lda runAddr
    sta hintAddr,x
    lda runAddr+1
    sta hintAddr+1,x
:   rts
.endproc

; Reads the MAT entry at ptr2 for mergeFree: intOp1 is its size. Returns
; KIND_FREE, KIND_SPARE or KIND_STOP (allocated, or the terminating entry)
; in A, and the flags of a compare with KIND_SPARE.
.proc entryKind
    jsr entrySize
    nop
    lda (ptr2),z            ; Z is 1: the high byte
    bmi A1
    ora intOp1
    beq Stop                ; The terminating entry
    lda #KIND_FREE
    bra DN
A1: cmp #$80
    bne Stop
    lda intOp1
    bne Stop
    lda #KIND_SPARE
    bra DN
Stop:
    lda #KIND_STOP
DN: cmp #KIND_SPARE
    rts
.endproc

; Adds intOp1 to runSize if the sum is below $8000. The carry is set if it
; is not, and runSize is unchanged.
.proc addRun
    clc
    lda runSize
    adc intOp1
    tax
    lda runSize+1
    adc intOp1+1
    bmi NO
    sta runSize+1
    stx runSize
    clc
    rts
NO: sec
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

    ; A free entry. The bank ends before its block.
TF: jsr bankX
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
TD: jsr saveMatEnd          ; X is bankIndex * 2

    ; A hint past the terminating entry moves to it
    lda hintPtr,x
    cmp ptr1
    lda hintPtr+1,x
    sbc ptr1+1
    bcs :+
    lda ptr1
    sta hintPtr,x
    lda ptr1+1
    sta hintPtr+1,x
    lda endAddr,x
    sta hintAddr,x
    lda endAddr+1,x
    sta hintAddr+1,x

    ; Drop the checkpoints of entries that were trimmed. The MAT now has
    ; (heapTop - ptr1) / 2 entries, so ceil(that / CKPT_SPACING) checkpoints
    ; can be valid: (heapTop - ptr1 + 255) / 256.
:   sec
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
; must be set for the bank. Also checks that no free entry is before the hint
; or larger than maxFree, and that no two free entries are next to each other
; (spare entries between them aside) unless they add up to $8000 or more.
.proc verifyHeap
    lda #0
    sta vEntries
    sta vEntries+1
    sta vHint
    sta vPrev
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

    ; Is this the hint? Its address must be the block's.
L2: jsr bankX
    lda hintPtr,x
    cmp ptr1
    bne L3
    lda hintPtr+1,x
    cmp ptr1+1
    bne L3
    lda hintAddr,x
    cmp tmp1
    bne Fail
    lda hintAddr+1,x
    cmp tmp2
    bne Fail
    inc vHint

L3: jsr readEntry
    beq End                 ; The terminating entry
    lda intOp1+1
    bmi Alloc               ; Allocated or spare

    ; A free entry must be at or after the hint and no larger than maxFree
    lda vHint
    beq Fail
    lda maxFree,x
    cmp intOp1
    lda maxFree+1,x
    sbc intOp1+1
    bcc Fail
    ; and mergeFree would have merged it with a free entry before it
    lda vPrev
    beq :+
    clc
    lda vPrevSz
    adc intOp1
    lda vPrevSz+1
    adc intOp1+1
    bpl Fail
:   lda #1
    sta vPrev
    lda intOp1
    sta vPrevSz
    lda intOp1+1
    sta vPrevSz+1
    bra Add

Fail:
    ldz #$23
    brk

Alloc:
    and #$7f
    sta intOp1+1
    ora intOp1
    beq Add                 ; A spare entry has no size and ends nothing
    lda #0
    sta vPrev

Add:
    clc                     ; Add the entry's size to the block address
    lda intOp1
    adc tmp1
    sta tmp1
    lda intOp1+1
    adc tmp2
    sta tmp2
    jsr incMATPtr
    inc vEntries
    lbne L1
    inc vEntries+1
    lbra L1

    ; ptr1 must be matEnd and tmp1 must be endAddr, and the walk must have
    ; passed the hint (which may be the terminating entry)
End:
    lda vHint
    beq Fail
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
.endproc
.endif ; end of ifdef __DEBUG__
