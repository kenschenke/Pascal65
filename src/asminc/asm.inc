; Assembly instructions

; Addressing Modes
; Name                          Example  Define
; ----------------------------  -------  --------------
; Immediate #$nn                $nnnn    IMMEDIATE
; Absolute                      $nn      ABSOLUTE
; X-Indexed Absolute            $nnnn,x  X_INDEXED_ABS
; Y-Indexed Absolute            $nnnn,y  Y_INDEXED_ABS
; Zero Page                     $nn      ZEROPAGE
; X-Indexed Zero Page           $nn,x    X_INDEXED_ZP
; Zero Page Indirect Y-Indexed  ($nn,y)  ZPINDIRECT

OC_AND_IMMEDIATE    = $29  ; and #$nn    2 bytes
OC_AND_ABSOLUTE     = $2d  ; and #nnnn   3 bytes
OC_AND_ZEROPAGE     = $25  ; and $nn     2 bytes
OC_EOR_IMMEDIATE    = $49  ; eor #$nn    2 bytes
OC_ORA_IMMEDIATE    = $09  ; ora #$99    2 bytes
OC_ORA_ABSOLUTE     = $0d  ; ora $nnnn   3 bytes
OC_ORA_ZEROPAGE     = $05  ; ora $nn     2 bytes

OC_BEQ              = $f0  ; beq $nn     2 bytes
OC_BNE              = $d0  ; bne $nn     2 bytes
OC_BPL              = $10  ; bpl $nn     2 bytes

OC_CLC              = $18
OC_SEC              = $38

OC_ADC_IMMEDIATE    = $69  ; adc #$nn    2 bytes
OC_ADC_ZEROPAGE     = $65  ; adc $nn     2 bytes
OC_CMP_IMMEDIATE    = $c9  ; cmp #$nn    2 bytes
OC_CMP_ABSOLUTE     = $cd  ; cmp $nnnn   3 bytes
OC_CPX_IMMEDIATE    = $e0  ; cpx #$nn    2 bytes
OC_SBC_IMMEDIATE    = $e9  ; sbc #$nn    2 bytes

OC_DEC_ABSOLUTE     = $ce  ; dec $nnnn   3 bytes
OC_DEC_ZEROPAGE     = $c6  ; dec $nn     2 bytes
OC_DEX              = $ca
OC_DEY              = $88
OC_INC_ZEROPAGE     = $e6  ; inc $nn     2 bytes
OC_INX              = $e8
OC_INY              = $c8

OC_JMP              = $4c  ; jmp $nnnn   3 bytes
OC_JMP_INDIRECT     = $6c  ; jmp ($nnnn) 3 bytes
OC_JSR              = $20  ; jsr $nnnn   3 bytes
OC_RTS              = $60
OC_NOP              = $ea

OC_LDA_IMMEDIATE    = $a9  ; lda #$nn    2 bytes
OC_LDA_ABSOLUTE     = $ad  ; lda $nnnn   3 bytes
OC_LDA_ABSOLUTEX    = $bd  ; lda $nnnn,x 3 bytes
OC_LDA_ZEROPAGE     = $a5  ; lda $nn     2 bytes
OC_LDA_X_INDEXED_ZP = $b5  ; lda $nn,x   2 bytes
OC_LDA_ZPINDIRECT   = $b1  ; lda ($nn,y) 2 bytes
OC_LDX_IMMEDIATE    = $a2  ; ldx #$nn    2 bytes
OC_LDX_ABSOLUTE     = $ae  ; ldx $nnnn   3 bytes
OC_LDX_ZEROPAGE     = $a6  ; ldx $nn     2 bytes
OC_LDY_IMMEDIATE    = $a0  ; ldy #$nn    2 bytes
OC_LDY_ZEROPAGE     = $a4  ; ldy $nn     2 bytes
OC_STA_ABSOLUTE     = $8d  ; sta $nnnn   3 bytes
OC_STA_ABSOLUTEX    = $9d  ; sta $nnnn,x 3 bytes
OC_STA_ZEROPAGE     = $85  ; sta $nn     2 bytes
OC_STA_ZPINDIRECT   = $91  ; sta ($nn,y) 2 bytes
OC_STA_X_INDEXED_ZP = $95  ; sta $nn,x   2 bytes
OC_STX_ABSOLUTE     = $8e  ; stx $nnnn   3 bytes
OC_STX_ZEROPAGE     = $86  ; stx $nn     2 bytes

OC_PLA              = $68
OC_PHA              = $48

OC_TAX              = $aa
OC_TAY              = $a8
OC_TSX              = $ba
OC_TXA              = $8a
OC_TXS              = $9a
OC_TYA              = $98

; Zero page addresses

ZP_BASE             = $04

ZP_SPL              = ZP_BASE + 0
ZP_SPH              = ZP_BASE + 1
ZP_SREGL            = ZP_BASE + 2
ZP_SREGH            = ZP_BASE + 3
ZP_PTR1L            = ZP_BASE + 4
ZP_PTR1H            = ZP_BASE + 5
ZP_PTR2L            = ZP_BASE + 6
ZP_PTR2H            = ZP_BASE + 7
ZP_PTR3L            = ZP_BASE + 8
ZP_PTR3H            = ZP_BASE + 9
ZP_PTR4L            = ZP_BASE + 10
ZP_PTR4H            = ZP_BASE + 11
ZP_TMP1             = ZP_BASE + 12
ZP_TMP2             = ZP_BASE + 13
ZP_TMP3             = ZP_BASE + 14
ZP_TMP4             = ZP_BASE + 15
ZP_INTOP1L          = ZP_BASE + 16
ZP_INTOP1H          = ZP_BASE + 17
ZP_INTOP2L          = ZP_BASE + 18
ZP_INTOP2H          = ZP_BASE + 19
ZP_INTOP32          = ZP_BASE + 20  ; 4 bytes
ZP_INTPTR           = ZP_BASE + 24  ; 2 bytes
ZP_STACKFRAMEL      = ZP_BASE + 26
ZP_STACKFRAMEH      = ZP_BASE + 27
ZP_SAVEDSTACK       = ZP_BASE + 28  ; Saved CPU stack pointer for exit()
ZP_NESTINGLEVEL     = ZP_BASE + 30
ZP_EXITHANDLER      = ZP_BASE + 31
ZP_FPBASE           = ZP_BASE + 33
ZP_FPBUF            = ZP_BASE + 77
ZP_TENSTABLE32      = ZP_BASE + 92
ZP_INPUTBUFPTRL     = ZP_BASE + 94
ZP_INPUTBUFPTRH     = ZP_BASE + 95

; Runtime jumptable locations

RT_BASE = $2028

; The runtime ABI version. Every runtime file name ends with it, such as
; core1 (see mkruntime.py), so a program is never linked with a runtime
; built for a different jump table. Raise it whenever the jump table, the
; zero-page contract or what an entry does with its inputs changes, as
; version 4 did when comp took string kinds (it compared them as numbers
; before) and version 5 when compare and branch was added
; (plans/codesize.md). mkruntime.py reads it from here.
RT_ABI_VERSION = 5

; The size of the jump table at RT_BASE, 3 bytes an entry
RT_JMPTBL_SIZE = $1e3

; Runtime packages (see rtpkg.inc), in the order they follow the core
RT_PKG_DYNARRAYS = 1
RT_PKG_FILES = 2
RT_PKG_TRIG = 3
RT_NUM_PKGS = 3

; Runtime features, one bit per package (package number N is bit N-1).
; Code generation links a package only if the program needs its feature.
RTF_DYNARRAYS = $01         ; SetLength is called
RTF_FILES = $02             ; a file variable is declared
RTF_TRIG = $04              ; Sin, Cos or Tan is called
RTF_ALL = $07

; The chain loader's hand-off to the editor. A program run from the IDE
; chains back to pascal65 on the system disk, so DEVNUM then names the
; system device. Its loader writes the magic and the work device here
; before loading pascal65 (prgChain.s), and the editor's main takes the
; device and clears the magic. $1600 - $1EFF is free for program use, and
; the chain loader and its filename end below RTERR_RECORD.
CHAIN_HANDOFF = $1EFD       ; 2 bytes magic, then the work device
CHAIN_MAGIC1 = $57          ; "W"
CHAIN_MAGIC2 = $44          ; "D"

; The record of a runtime error (runtimeError, rterror.s): 2 bytes magic,
; then the error code. A program that gets one still runs its cleanup,
; which chains to the next PRG, so compilertestasm's "done" looks here
; for a test that ended with one, then clears it. The compile step clears
; it before the tests run.
RTERR_RECORD = $1EFA
RTERR_MAGIC1 = $45          ; "E"
RTERR_MAGIC2 = $52          ; "R"
.assert RTERR_RECORD + 3 <= CHAIN_HANDOFF, error, "RTERR_RECORD overlaps"

; Runtime modes, chosen by the $StaticRuntime and $DynamicRuntime
; directives
RT_MODE_DYNAMIC = 0         ; the default: the program loads runtimeN
RT_MODE_STATIC = 1          ; the split runtime is linked into the program

; The dynamic runtime, runtimeN, loads at rtLow, a page boundary, and ends
; at or below $BFFF. It starts with this header, then the jump table (which
; a program copies to RT_BASE), then the rest of the runtime.
RTH_MAGIC = 0               ; 4 bytes, ASCII "P65R"
RTH_VERSION = 4             ; RT_ABI_VERSION
RTH_LOW = 5                 ; rtLow, the load address
RTH_BSS = 7                 ; the runtime's BSS
RTH_BSSLEN = 9
RTH_SIZE = 11
RTH_MAGIC0 = $50            ; "P65R" in ASCII, not PETSCII
RTH_MAGIC1 = $36
RTH_MAGIC2 = $35
RTH_MAGIC3 = $52

RT_STACKCLEANUP         = RT_BASE + 0
RT_STACKINIT            = RT_BASE + 3
RT_PUSHINTSTACK         = RT_BASE + 6
RT_CALCSTACKOFFSET      = RT_BASE + 9
RT_STOREINTSTACK        = RT_BASE + 12
RT_PUSHADDRSTACK        = RT_BASE + 15
RT_FILEOPEN             = RT_BASE + 18
RT_POPTOINTOP1          = RT_BASE + 21
RT_POPTOINTOP2          = RT_BASE + 24
RT_PUSHFROMINTOP1       = RT_BASE + 27
RT_PUSHREALSTACK        = RT_BASE + 30
RT_STOREREALSTACK       = RT_BASE + 33
RT_POPTOREAL            = RT_BASE + 36
RT_FILECLOSE            = RT_BASE + 39
RT_EOF                  = RT_BASE + 42
RT_PUSHBYTESTACK        = RT_BASE + 45
RT_SETIORESULT          = RT_BASE + 48
RT_PUSHSTACKFRAMEHEADER = RT_BASE + 51
RT_RETURNFROMROUTINE    = RT_BASE + 54
RT_POPTOINTOP1AND2      = RT_BASE + 57
RT_GETIORESULT          = RT_BASE + 60
RT_FILEERASE            = RT_BASE + 63
RT_STOREINT32STACK      = RT_BASE + 66
RT_PUSHFROMINTOP1AND2   = RT_BASE + 69
RT_FILEASSIGN           = RT_BASE + 72
RT_RUNTIMEERRORINIT     = RT_BASE + 75
RT_FILERENAME           = RT_BASE + 78
RT_FILEFREE             = RT_BASE + 81
RT_HEAPINIT             = RT_BASE + 84
RT_HEAPALLOC            = RT_BASE + 87
RT_HEAPFREE             = RT_BASE + 90
RT_INITTENSTABLE32      = RT_BASE + 93
RT_CLEARINPUTBUF        = RT_BASE + 96
RT_POPEAX               = RT_BASE + 99
RT_INCSP4               = RT_BASE + 102
RT_WRITEVALUE           = RT_BASE + 105
RT_LEFTPAD              = RT_BASE + 108
RT_PRINTZ               = RT_BASE + 111
RT_STRCASE              = RT_BASE + 114
RT_TRIM                 = RT_BASE + 117
RT_INITFILEIO           = RT_BASE + 120
RT_SETFH                = RT_BASE + 123
RT_RESETSTRBUFFER       = RT_BASE + 126
RT_GETSTRBUFFER         = RT_BASE + 129
RT_WRITESTRLITERAL      = RT_BASE + 132
RT_CLEARKEYBUF          = RT_BASE + 135
RT_GETKEY               = RT_BASE + 138
RT_STRCOMPARE           = RT_BASE + 141
RT_PUSHAX               = RT_BASE + 144
RT_ABS                  = RT_BASE + 147
RT_ADD                  = RT_BASE + 150
RT_ASSIGN               = RT_BASE + 153
RT_MULTIPLY             = RT_BASE + 156
RT_DIVIDE               = RT_BASE + 159
RT_DIVINT               = RT_BASE + 162
RT_COMP                 = RT_BASE + 165
RT_SUBTRACT             = RT_BASE + 168
RT_MOD                  = RT_BASE + 171
RT_SQR                  = RT_BASE + 174
RT_FLOATNEG             = RT_BASE + 177
RT_NEGATE               = RT_BASE + 180
RT_PRED                 = RT_BASE + 183
RT_SUCC                 = RT_BASE + 186
RT_PRECRD               = RT_BASE + 189
RT_CALCARRAYELEM        = RT_BASE + 192
RT_CALCRECORD           = RT_BASE + 195
RT_PUSHEAX              = RT_BASE + 198
RT_CLONEDECL            = RT_BASE + 201
RT_WRITECHARARRAY       = RT_BASE + 204
RT_READCHARARRAYFROMINPUT = RT_BASE + 207
RT_FLOATTOINT16         = RT_BASE + 210
RT_FPOUT                = RT_BASE + 213
RT_MEMCOPY              = RT_BASE + 216
RT_READFLOATFROMINPUT   = RT_BASE + 219
RT_READINTFROMINPUT     = RT_BASE + 222
RT_STRTOFLOAT           = RT_BASE + 225
RT_CONCATSTRING         = RT_BASE + 228
RT_ASSIGNSTRING         = RT_BASE + 231
RT_CONVERTSTRING        = RT_BASE + 234
RT_READSTRINGFROMINPUT  = RT_BASE + 237
RT_STRINGSUBSCRIPTREAD  = RT_BASE + 240
RT_STRINGSUBSCRIPTCALC  = RT_BASE + 243
RT_LIBLOADPARAM         = RT_BASE + 246
RT_LIBRETURNVALUE       = RT_BASE + 249
RT_LIBSTOREVARPARAM     = RT_BASE + 252
RT_STRPOS               = RT_BASE + 255
RT_BEGINSWITH           = RT_BASE + 258
RT_ENDSWITH             = RT_BASE + 261
RT_CONTAINS             = RT_BASE + 264
RT_READCHARFROMINPUT    = RT_BASE + 267
RT_BITWISEAND           = RT_BASE + 270
RT_BITWISEOR            = RT_BASE + 273
RT_BITWISELSHIFT        = RT_BASE + 276
RT_BITWISERSHIFT        = RT_BASE + 279
RT_BITWISEINVERT        = RT_BASE + 282
RT_SINE                 = RT_BASE + 285
RT_COSINE               = RT_BASE + 288
RT_TANGENT              = RT_BASE + 291
RT_INITDECL             = RT_BASE + 294
RT_FREEDECL             = RT_BASE + 297
RT_STRINGINIT           = RT_BASE + 300
RT_PUSHVAR              = RT_BASE + 303
RT_READVAR              = RT_BASE + 306
RT_WRITEBYTES           = RT_BASE + 309
RT_READBYTES            = RT_BASE + 312
RT_CONVERTINT           = RT_BASE + 315
RT_LIBSTACKFRAME        = RT_BASE + 318
RT_LIBCALLROUTINE       = RT_BASE + 321
RT_ADDIRQHANDLER        = RT_BASE + 324
RT_IRQCLEANUP           = RT_BASE + 327
RT_LIBSTACKCLEANUP      = RT_BASE + 330
RT_BITWISEXOR           = RT_BASE + 333
RT_SETARRAYLENGTH       = RT_BASE + 336
RT_SETSTRINGINPUT       = RT_BASE + 339
RT_PUSHFRAME            = RT_BASE + 348
RT_PUSHVARADDR          = RT_BASE + 351
RT_PUSHVARINLINE        = RT_BASE + 354
RT_ASSIGNVAR            = RT_BASE + 357
RT_ASSIGNSTRVAR         = RT_BASE + 360
RT_PUSHFRAMECALL        = RT_BASE + 363
RT_CALLROUTINE          = RT_BASE + 366
RT_CALLLIBROUTINE       = RT_BASE + 369
RT_POPFRAMEN            = RT_BASE + 372
RT_BRANCHIFFALSE        = RT_BASE + 375
RT_BRANCHIFTRUE         = RT_BASE + 378
RT_CONVERTINLINE        = RT_BASE + 381
RT_CONVERTSTRPARAM      = RT_BASE + 384
RT_PUSHRETADDR          = RT_BASE + 387
RT_POPANDFREE           = RT_BASE + 390
RT_PUSHBYTEINLINE       = RT_BASE + 393
RT_PUSHINTINLINE        = RT_BASE + 396
RT_PUSHGLOBALINLINE     = RT_BASE + 399
RT_PUSHGLOBALADDR       = RT_BASE + 402
RT_ASSIGNINLINE         = RT_BASE + 405
RT_ASSIGNSTRINLINE      = RT_BASE + 408
RT_COMPINLINE           = RT_BASE + 411
RT_ADDINLINE            = RT_BASE + 414
RT_SUBINLINE            = RT_BASE + 417
RT_PUSHFRAMECALL2       = RT_BASE + 420
RT_CALLROUTINE2         = RT_BASE + 423
RT_CALLLIBROUTINE2      = RT_BASE + 426
; The overlay manager's calls (plans/overlays.md). Code generation writes
; them. Each JSR is followed by inline bytes, the overlay's number filled
; in by the linker:
;    RT_CALLOVLROUTINE   level, overlay, address (2 bytes)
;    RT_CALLOVLROUTINE2  overlay, address (2): a routine at level 2
;    RT_CALLOVLINIT      overlay, address (2): a unit's init block (OIC)
; The manager isn't in the runtime, whose entries raise
; rteUnimplementedRuntimeFeature. The linker puts it in a program that
; has overlay units (ovlmgr.inc in linkerasm), and its init patches them.
RT_CALLOVLROUTINE       = RT_BASE + 429
RT_CALLOVLROUTINE2      = RT_BASE + 432
RT_CALLOVLINIT          = RT_BASE + 435
; runtimeError, for code outside the runtime: the error's code in A
RT_RUNTIMEERROR         = RT_BASE + 438
; Assigns a whole record or array (assignDecl in decl.s): the declaration
; block in A/X, the kind in Y (2 a record, 5 an array, $85 a dynamic
; array), the target on top of the runtime stack and the source under it
RT_ASSIGNDECL           = RT_BASE + 441
; Compare and branch: compInline's three bytes, then the branch target (2
; bytes). The Boolean isn't left on the stack.
RT_COMPBRANCHFALSE      = RT_BASE + 444
RT_COMPBRANCHTRUE       = RT_BASE + 447
; Flags in compInline's comparison byte (and compBranchFalse's and
; compBranchTrue's): And or Or the result with the Boolean under the
; operands, as IC_AND and IC_ORA do
RT_COMP_AND             = $80
RT_COMP_OR              = $40
; Level 2 forms of pushVarInline and pushVarAddr (a routine's own
; variables): the offset and the type (pushVarInline2), or the offset
; (pushVarAddr2), follow the JSR
RT_PUSHVARINLINE2       = RT_BASE + 450
RT_PUSHVARADDR2         = RT_BASE + 453
; Assign to a variable at level 1 (a global) or 2: the offset, the
; variable's type and the value's type follow the JSR (assignInline with
; the variable's address in its bytes). A global's offset is relocated as
; pushGlobalAddr's is.
RT_ASSIGNGLOBAL         = RT_BASE + 456
RT_ASSIGNVAR2           = RT_BASE + 459
; The same for a String variable: the offset and the value's type
; (assignStrInline)
RT_ASSIGNSTRGLOBAL      = RT_BASE + 462
RT_ASSIGNSTRVAR2        = RT_BASE + 465
; Push the byte 0 or 1 (pushByteInline without its byte)
RT_PUSHZERO             = RT_BASE + 468
RT_PUSHONE              = RT_BASE + 471
; callRoutine, callRoutine2 and callLibRoutine2 with popFrameN's byte,
; plus RT_CALL_POPS, after the address: the routine's return pops the
; parameters and the frame, so no popFrameN follows
RT_CALLROUTINEN         = RT_BASE + 474
RT_CALLROUTINE2N        = RT_BASE + 477
RT_CALLLIBROUTINE2N     = RT_BASE + 480
RT_CALL_POPS            = $40
