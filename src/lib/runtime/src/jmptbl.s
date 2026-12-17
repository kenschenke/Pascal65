;
; jmptbl.s
; Ken Schenke (kenschenke@gmail.com)
;
; Runtime library entry points
; 
; Copyright (c) 2024
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;

; Jump table at the start of the runtime library

.import rtStackCleanup, rtStackInit, pushIntStack, calcStackOffset
.import storeIntStack, pushAddrStack, popToIntOp1
.import popToIntOp2, pushFromIntOp1, pushRealStack, storeRealStack
.import popToReal, pushByteStack
.import pushStackFrameHeader, returnFromRoutine
.import pushFrame, pushVarAddr
.import pushVarInline, assignVar, assignStrVar
.import pushFrameCall, callRoutine, callLibRoutine, popFrameN
.import branchIfFalse, branchIfTrue, convertInline, convertStrParam
.import pushRetAddr, popAndFree, pushByteInline, pushIntInline
.import pushGlobalInline, pushGlobalAddr, assignInline, assignStrInline
.import compInline, addInline, subInline, compBranchFalse, compBranchTrue
.import pushFrameCall2, callRoutine2, callLibRoutine2
.import pushVarInline2, pushVarAddr2, assignGlobal, assignVar2
.import assignStrGlobal, assignStrVar2, pushZero, pushOne
.import callRoutineN, callRoutine2N, callLibRoutine2N
.import noOverlays, runtimeError
.import popToIntOp1And2
.import storeInt32Stack, pushFromIntOp1And2, getKey, clearKeyBuf

.import runtimeErrorInit, popeax, incsp4, pushax
.import irqCallBegin, irqCallEnd

.import heapInit, heapAlloc, heapFree, rtInitTensTable32, clearInputBuf
.import writeValue, leftpad, printz, strCase, trim, initFileIo, setFh
.import resetStringBuffer, getStringBuffer, writeStringLiteral
.import strCompare, abs, add, assign, multiply, divide, divint, comp
.import subtract, modulus, sqr, floatNeg, negate, pred, succ, PRECRD
.import calcArrayElem, calcRecordOffset, pusheax
.import writeCharArray, readCharArrayFromInput, floatToInt16, FPOUT
.import memcopy, readFloatFromInput, readIntFromInput, _strToFloat
.import concatString, assignString, convertString, readStringFromInput
.import stringSubscriptRead, stringSubscriptCalc
.import loadParam, storeVarParam, returnVal, strPos, beginswith, endswith
.import contains, readCharFromInput, andBitwise, orBitwise
.import lshiftBitwise, rshiftBitwise, invertBitwise
.import stringInit, pushVar, readVar
.import isEOF, setIOResult, getIOResult, convertType
.import libStackHeader, libCallRoutine, addIrqHandler, irqCleanup
.import initDecl, freeDecl, cloneDecl, assignDecl, libStackCleanup, xorBitwise
.import setStringInput

; Entries for the runtime packages (see rtpkg.inc). In the core they point
; at a stub that raises rtePackageNotLinked, and codegen patches the ones
; for the packages it links. The full runtime (FULLRT) has every package
; linked in.
.ifdef FULLRT
.import setArrayLength
.import fileOpen, fileClose, fileErase, fileAssign, fileRename, fileFree
.import writeBytes, readBytes
.import sine, cosine, tangent
.else
.import noDynArrays, noFiles, noTrig
setArrayLength = noDynArrays
fileOpen = noFiles
fileClose = noFiles
fileErase = noFiles
fileAssign = noFiles
fileRename = noFiles
fileFree = noFiles
writeBytes = noFiles
readBytes = noFiles
sine = noTrig
cosine = noTrig
tangent = noTrig
.endif

.segment "JMPTBL"

jmp rtStackCleanup       ; BASE + 0
jmp rtStackInit          ; BASE + 3
jmp pushIntStack         ; BASE + 6
jmp calcStackOffset      ; BASE + 9
jmp storeIntStack        ; BASE + 12
jmp pushAddrStack        ; BASE + 15
jmp fileOpen             ; BASE + 18
jmp popToIntOp1          ; BASE + 21
jmp popToIntOp2          ; BASE + 24
jmp pushFromIntOp1       ; BASE + 27
jmp pushRealStack        ; BASE + 30
jmp storeRealStack       ; BASE + 33
jmp popToReal            ; BASE + 36
jmp fileClose            ; BASE + 39
jmp isEOF                ; BASE + 42
jmp pushByteStack        ; BASE + 45
jmp setIOResult          ; BASE + 48
jmp pushStackFrameHeader ; BASE + 51
jmp returnFromRoutine    ; BASE + 54
jmp popToIntOp1And2      ; BASE + 57
jmp getIOResult          ; BASE + 60
jmp fileErase            ; BASE + 63
jmp storeInt32Stack      ; BASE + 66
jmp pushFromIntOp1And2   ; BASE + 69
jmp fileAssign           ; BASE + 72
jmp runtimeErrorInit     ; BASE + 75
jmp fileRename           ; BASE + 78
jmp fileFree             ; BASE + 81
jmp heapInit             ; BASE + 84
jmp heapAlloc            ; BASE + 87
jmp heapFree             ; BASE + 90
jmp rtInitTensTable32    ; BASE + 93
jmp clearInputBuf        ; BASE + 96
jmp popeax               ; BASE + 99
jmp incsp4               ; BASE + 102
jmp writeValue           ; BASE + 105
jmp leftpad              ; BASE + 108
jmp printz               ; BASE + 111
jmp strCase              ; BASE + 114
jmp trim                 ; BASE + 117
jmp initFileIo           ; BASE + 120
jmp setFh                ; BASE + 123
jmp resetStringBuffer    ; BASE + 126
jmp getStringBuffer      ; BASE + 129
jmp writeStringLiteral   ; BASE + 132
jmp clearKeyBuf          ; BASE + 135
jmp getKey               ; BASE + 138
jmp strCompare           ; BASE + 141
jmp pushax               ; BASE + 144
jmp abs                  ; BASE + 147
jmp add                  ; BASE + 150
jmp assign               ; BASE + 153
jmp multiply             ; BASE + 156
jmp divide               ; BASE + 159
jmp divint               ; BASE + 162
jmp comp                 ; BASE + 165
jmp subtract             ; BASE + 168
jmp modulus              ; BASE + 171
jmp sqr                  ; BASE + 174
jmp floatNeg             ; BASE + 177
jmp negate               ; BASE + 180
jmp pred                 ; BASE + 183
jmp succ                 ; BASE + 186
jmp PRECRD               ; BASE + 189
jmp calcArrayElem        ; BASE + 192
jmp calcRecordOffset     ; BASE + 195
jmp pusheax              ; BASE + 198
jmp cloneDecl            ; BASE + 201
jmp writeCharArray       ; BASE + 204
jmp readCharArrayFromInput ; BASE + 207
jmp floatToInt16         ; BASE + 210
jmp FPOUT                ; BASE + 213
jmp memcopy              ; BASE + 216
jmp readFloatFromInput   ; BASE + 219
jmp readIntFromInput     ; BASE + 222
jmp _strToFloat          ; BASE + 225
jmp concatString         ; BASE + 228
jmp assignString         ; BASE + 231
jmp convertString        ; BASE + 234
jmp readStringFromInput  ; BASE + 237
jmp stringSubscriptRead  ; BASE + 240
jmp stringSubscriptCalc  ; BASE + 243
jmp loadParam            ; BASE + 246
jmp returnVal            ; BASE + 249
jmp storeVarParam        ; BASE + 252
jmp strPos               ; BASE + 255
jmp beginswith           ; BASE + 258
jmp endswith             ; BASE + 261
jmp contains             ; BASE + 264
jmp readCharFromInput    ; BASE + 267
jmp andBitwise           ; BASE + 270
jmp orBitwise            ; BASE + 273
jmp lshiftBitwise        ; BASE + 276
jmp rshiftBitwise        ; BASE + 279
jmp invertBitwise        ; BASE + 282
jmp sine                 ; BASE + 285
jmp cosine               ; BASE + 288
jmp tangent              ; BASE + 291
jmp initDecl             ; BASE + 294
jmp freeDecl             ; BASE + 297
jmp stringInit           ; BASE + 300
jmp pushVar              ; BASE + 303
jmp readVar              ; BASE + 306
jmp writeBytes           ; BASE + 309
jmp readBytes            ; BASE + 312
jmp convertType          ; BASE + 315
jmp libStackHeader       ; BASE + 318
jmp libCallRoutine       ; BASE + 321
jmp addIrqHandler        ; BASE + 324
jmp irqCleanup           ; BASE + 327
jmp libStackCleanup      ; BASE + 330
jmp xorBitwise           ; BASE + 333
jmp setArrayLength       ; BASE + 336
jmp setStringInput       ; BASE + 339
jmp irqCallBegin         ; BASE + 342
jmp irqCallEnd           ; BASE + 345
jmp pushFrame            ; BASE + 348
jmp pushVarAddr          ; BASE + 351
jmp pushVarInline        ; BASE + 354
jmp assignVar            ; BASE + 357
jmp assignStrVar         ; BASE + 360
jmp pushFrameCall        ; BASE + 363
jmp callRoutine          ; BASE + 366
jmp callLibRoutine       ; BASE + 369
jmp popFrameN            ; BASE + 372
jmp branchIfFalse        ; BASE + 375
jmp branchIfTrue         ; BASE + 378
jmp convertInline        ; BASE + 381
jmp convertStrParam      ; BASE + 384
jmp pushRetAddr          ; BASE + 387
jmp popAndFree           ; BASE + 390
jmp pushByteInline       ; BASE + 393
jmp pushIntInline        ; BASE + 396
jmp pushGlobalInline     ; BASE + 399
jmp pushGlobalAddr       ; BASE + 402
jmp assignInline         ; BASE + 405
jmp assignStrInline      ; BASE + 408
jmp compInline           ; BASE + 411
jmp addInline            ; BASE + 414
jmp subInline            ; BASE + 417
jmp pushFrameCall2       ; BASE + 420
jmp callRoutine2         ; BASE + 423
jmp callLibRoutine2      ; BASE + 426
jmp noOverlays           ; BASE + 429 (patched by the overlay manager)
jmp noOverlays           ; BASE + 432
jmp noOverlays           ; BASE + 435
jmp runtimeError         ; BASE + 438
jmp assignDecl           ; BASE + 441
jmp compBranchFalse      ; BASE + 444
jmp compBranchTrue       ; BASE + 447
jmp pushVarInline2       ; BASE + 450
jmp pushVarAddr2         ; BASE + 453
jmp assignGlobal         ; BASE + 456
jmp assignVar2           ; BASE + 459
jmp assignStrGlobal      ; BASE + 462
jmp assignStrVar2        ; BASE + 465
jmp pushZero             ; BASE + 468
jmp pushOne              ; BASE + 471
jmp callRoutineN         ; BASE + 474
jmp callRoutine2N        ; BASE + 477
jmp callLibRoutine2N     ; BASE + 480
