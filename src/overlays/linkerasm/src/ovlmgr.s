;
; ovlmgr.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The overlay manager, assembled twice (ovlmgr.inc)
;
; The linker puts the manager at a page in a program with overlay units
; (rtlayout.inc). It is assembled here at two pages, OVLMGR_ORG_A and
; OVLMGR_ORG_B. At a page boundary an address's low byte is the same
; wherever the manager goes, so the copies differ only in the high bytes
; of its own addresses, by one. writeOvlMgr (genObjCode.s) writes copy A
; with each such byte moved to the manager's page.

.include "asm.inc"
.include "rtlayout.inc"
.include "error.inc"
.include "c64.inc"
.include "cbm_kernal.inc"

.export ovlMgrA, ovlMgrB, OVLMGR_SIZE, OVLMGR_BSS, OVLMGR_THUNK:abs

; In DATA: the linker writes it into programs, it doesn't run here
.data

ovlMgrA:
.scope MgrA
.org ::OVLMGR_ORG_A
.include "ovlmgr.inc"
.reloc
.endscope

ovlMgrB:
.scope MgrB
.org ::OVLMGR_ORG_B
.include "ovlmgr.inc"
.reloc
.endscope

OVLMGR_SIZE = MgrA::mgrEnd - MgrA::mgrStart
OVLMGR_BSS = MgrA::mgrBssEnd - MgrA::mgrEnd
; "ovlthunk", which @ of an overlay routine calls (ovlmgr.inc)
OVLMGR_THUNK = MgrA::ovlMakeThunk - MgrA::mgrStart
.assert MgrB::mgrEnd - MgrB::mgrStart = OVLMGR_SIZE, error, "the copies differ"
.assert MgrA::ovlInit = MgrA::mgrStart, error, "ovlInit must be first"
