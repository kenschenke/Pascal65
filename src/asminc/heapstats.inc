;
; heapstats.inc
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The heap's statistics (memheap.s in asmlib), at the address getHeapStats
; gives (plans/compilermem.md). Sizes are in bytes. The span is what the
; banks can no longer give a new block: each bank's blocks up to its last,
; free or not, and its MAT. Each peak is the most its value has been since
; clearMemHeap or resetHeapPeak.

.struct HEAPSTATS
    used .faraddr           ; in allocated blocks
    blocks .word            ; allocated blocks
    span .faraddr
    peakUsed .faraddr
    peakBlocks .word        ; blocks when used reached peakUsed
    peakSpan .faraddr
.endstruct
