;
; tests.s
; Ken Schenke (kenschenke@gmail.com)
;
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; The declaration block tests, in the script language of decl.inc. A
; failure names the test (its number in the table, from 1) and the step
; in it.
;
; The declaration blocks are laid out as decl.s describes them and icode
; writes them. Each test's types are described beside their blocks, with
; the offset of each field or element.

.include "decl.inc"

.export tests

; Element and member types in a declaration block (decl.s)
DT_SCALAR = 0
DT_RECORD = 2
DT_STRING = 3
DT_FILE = 4
DT_ARRAY = 5

.data

tests:
    .addr tRecord           ; 1
    .addr tNested           ; 2
    .addr tFieldTarget      ; 3
    .addr tArrayRecords     ; 4
    .addr tStringArray      ; 5
    .addr tArrayArrays      ; 6
    .addr tScalarArray      ; 7
    .addr tDynLonger        ; 8
    .addr tDynShorter       ; 9
    .addr tDynEmpty         ; 10
    .addr tDynRecords       ; 11
    .addr tDynScalar        ; 12
    .addr tSelfRecord       ; 13
    .addr tSelfStatic       ; 14
    .addr tSelfDynamic      ; 15
    .addr 0

; R1 = Record a : Integer; s, t : String; b : Word End (8 bytes)
;   a 0, s 2, t 4, b 6
declR1:
    .word 0, 8
    .byte DT_STRING
    .word 0, 2
    .byte DT_STRING
    .word 0, 4
    .byte 0

; S3 = Array[1..3] Of String (12 bytes): elements at 6, 8 and 10
declS3:
    .word 0, 1, 3, 2, 0, 0, 0
    .byte DT_STRING

; R2 = Record n : Integer; inner : R1; list : S3; name : String End
; (24 bytes)
;   n 0, inner 2 (its a 2, s 4, t 6, b 8), list 10 (its elements 16, 18
;   and 20), name 22
declR2:
    .word 0, 24
    .byte DT_RECORD
    .word declR1, 2
    .byte DT_ARRAY
    .word declS3, 10
    .byte DT_STRING
    .word 0, 22
    .byte 0

; Array[0..2] Of R1 (30 bytes): elements at 6, 14 and 22
declAR:
    .word 0, 0, 2, 8, 0, 0, declR1
    .byte DT_RECORD

; Array[1..2] Of S3 (30 bytes): elements at 6 (its strings 12, 14 and
; 16) and 18 (its strings 24, 26 and 28)
declAA:
    .word 0, 1, 2, 12, 0, 0, declS3
    .byte DT_ARRAY

; Array[1..4] Of Integer (14 bytes): elements at 6, 8, 10 and 12
declAI:
    .word 0, 1, 4, 2, 0, 0, 0
    .byte DT_SCALAR

; Array Of String (dynamic): elements from 6, 2 bytes each
declDS:
    .word 0, 0, $ffff, 2, 0, 0, 0
    .byte DT_STRING

; Array Of R1 (dynamic): elements from 6, 8 bytes each
declDR:
    .word 0, 0, $ffff, 8, 0, 0, declR1
    .byte DT_RECORD

; Array Of Integer (dynamic)
declDI:
    .word 0, 0, $ffff, 2, 0, 0, 0
    .byte DT_SCALAR

; Files can't be assigned, but a clone marks a file member as a copy (bit
; 0 of its fourth byte), so a file shows whether assignDecl cloned.
; FR = Record i : Integer; f : File End (6 bytes): f's fourth byte at 5
declFR:
    .word 0, 6
    .byte DT_FILE
    .word 0, 2
    .byte 0

; Array[1..2] Of File (14 bytes): the files' fourth bytes at 9 and 13
declSF:
    .word 0, 1, 2, 4, 0, 0, 0
    .byte DT_FILE

; Array Of File (dynamic): the files from 6, 4 bytes each
declDF:
    .word 0, 0, $ffff, 4, 0, 0, 0
    .byte DT_FILE

; A record of strings. The target's own strings are freed (or the heap
; isn't empty at the end), it gets its own copies, and changing the
; source leaves it alone.
tRecord:
    NEW 0, 8                ; The source
    WORD 0, 0, $1234
    STR 0, 2, "alpha"
    STR 0, 4, "beta"
    WORD 0, 6, $5678
    NEW 1, 8                ; The target
    WORD 1, 0, $1111
    STR 1, 2, "old one"
    STR 1, 4, "old two"
    WORD 1, 6, $2222
    ASSIGN declR1, K_RECORD, 0, 0, 1, 0
    CHKW 1, 0, $1234
    CHKS 1, 2, "alpha"
    CHKS 1, 4, "beta"
    CHKW 1, 6, $5678
    DIFF 0, 2, 1, 2
    DIFF 0, 4, 1, 4
    CHKS 0, 2, "alpha"      ; The source is unchanged
    CHKS 0, 4, "beta"
    WORD 0, 0, $9999        ; Change the source
    SETC 0, 2, 1, 'x'
    SETC 0, 4, 4, 'y'
    CHKW 1, 0, $1234
    CHKS 1, 2, "alpha"
    CHKS 1, 4, "beta"
    CHKS 0, 2, "xlpha"
    FREE declR1, K_RECORD, 0
    FREE declR1, K_RECORD, 1
    EMPTY
    TEND

; A record holding a sub-record with strings, an array of strings and a
; string
tNested:
    NEW 0, 24               ; The source
    WORD 0, 0, 7
    WORD 0, 2, $0101
    STR 0, 4, "in s"
    STR 0, 6, "in t"
    WORD 0, 8, $0202
    HDR 0, 10, 1, 3, 2
    STR 0, 16, "one"
    STR 0, 18, "two"
    STR 0, 20, "three"
    STR 0, 22, "name"
    NEW 1, 24               ; The target
    WORD 1, 0, 8
    STR 1, 4, "x"
    STR 1, 6, ""
    HDR 1, 10, 1, 3, 2
    STR 1, 16, "uno"
    STR 1, 18, "dos"
    STR 1, 20, "tres"
    STR 1, 22, "nombre"
    ASSIGN declR2, K_RECORD, 0, 0, 1, 0
    CHKW 1, 0, 7
    CHKW 1, 2, $0101
    CHKS 1, 4, "in s"
    CHKS 1, 6, "in t"
    CHKW 1, 8, $0202
    CHKW 1, 10, 1
    CHKW 1, 12, 3
    CHKW 1, 14, 2
    CHKS 1, 16, "one"
    CHKS 1, 18, "two"
    CHKS 1, 20, "three"
    CHKS 1, 22, "name"
    DIFF 0, 4, 1, 4
    DIFF 0, 6, 1, 6
    DIFF 0, 16, 1, 16
    DIFF 0, 18, 1, 18
    DIFF 0, 20, 1, 20
    DIFF 0, 22, 1, 22
    SETC 0, 4, 1, 'z'       ; Change the source
    SETC 0, 18, 2, 'z'
    SETC 0, 22, 1, 'z'
    CHKS 1, 4, "in s"
    CHKS 1, 18, "two"
    CHKS 1, 22, "name"
    FREE declR2, K_RECORD, 0
    FREE declR2, K_RECORD, 1
    EMPTY
    TEND

; A record stored inline in a field (outer.inner := r) and an array
; stored inline (outer.list := l). The rest of the outer record is
; untouched.
tFieldTarget:
    NEW 0, 8                ; r
    WORD 0, 0, $4321
    STR 0, 2, "field s"
    STR 0, 4, "field t"
    WORD 0, 6, $8765
    NEW 1, 24               ; outer
    WORD 1, 0, 99
    STR 1, 4, "was s"
    STR 1, 6, "was t"
    HDR 1, 10, 1, 3, 2
    STR 1, 16, "a"
    STR 1, 18, "b"
    STR 1, 20, "c"
    STR 1, 22, "outer"
    NEW 2, 12               ; l
    HDR 2, 0, 1, 3, 2
    STR 2, 6, "l1"
    STR 2, 8, "l2"
    STR 2, 10, "l3"
    ASSIGN declR1, K_RECORD, 0, 0, 1, 2
    CHKW 1, 0, 99
    CHKW 1, 2, $4321
    CHKS 1, 4, "field s"
    CHKS 1, 6, "field t"
    CHKW 1, 8, $8765
    CHKS 1, 16, "a"
    CHKS 1, 22, "outer"
    DIFF 0, 2, 1, 4
    ASSIGN declS3, K_ARRAY, 2, 0, 1, 10
    CHKW 1, 10, 1
    CHKW 1, 12, 3
    CHKS 1, 16, "l1"
    CHKS 1, 18, "l2"
    CHKS 1, 20, "l3"
    CHKS 1, 22, "outer"
    DIFF 2, 8, 1, 18
    ; And back: a field as the source (r := outer.inner)
    SETC 1, 4, 1, 'F'
    ASSIGN declR1, K_RECORD, 1, 2, 0, 0
    CHKS 0, 2, "Field s"
    DIFF 0, 2, 1, 4
    FREE declR1, K_RECORD, 0
    FREE declR2, K_RECORD, 1
    FREE declS3, K_ARRAY, 2
    EMPTY
    TEND

; An array of records, whole and as an element target (list[i] := item)
tArrayRecords:
    NEW 0, 30               ; The source
    HDR 0, 0, 0, 2, 8
    WORD 0, 6, 10
    STR 0, 8, "r0 s"
    STR 0, 10, "r0 t"
    WORD 0, 14, 11
    STR 0, 16, "r1 s"
    STR 0, 18, "r1 t"
    WORD 0, 22, 12
    STR 0, 24, "r2 s"
    STR 0, 26, "r2 t"
    NEW 1, 30               ; The target
    HDR 1, 0, 0, 2, 8
    STR 1, 8, "q"
    STR 1, 10, "q"
    STR 1, 16, "q"
    STR 1, 18, "q"
    STR 1, 24, "q"
    STR 1, 26, "q"
    ASSIGN declAR, K_ARRAY, 0, 0, 1, 0
    CHKW 1, 0, 0
    CHKW 1, 2, 2
    CHKW 1, 4, 8
    CHKW 1, 6, 10
    CHKS 1, 8, "r0 s"
    CHKS 1, 10, "r0 t"
    CHKW 1, 14, 11
    CHKS 1, 16, "r1 s"
    CHKS 1, 18, "r1 t"
    CHKW 1, 22, 12
    CHKS 1, 24, "r2 s"
    CHKS 1, 26, "r2 t"
    DIFF 0, 8, 1, 8
    DIFF 0, 18, 1, 18
    DIFF 0, 26, 1, 26
    SETC 0, 16, 1, 'x'
    CHKS 1, 16, "r1 s"
    ; An element target: target[1] := item
    NEW 2, 8                ; item
    WORD 2, 0, 77
    STR 2, 2, "item s"
    STR 2, 4, "item t"
    ASSIGN declR1, K_RECORD, 2, 0, 1, 14
    CHKW 1, 14, 77
    CHKS 1, 16, "item s"
    CHKS 1, 18, "item t"
    CHKS 1, 8, "r0 s"       ; Its neighbors are untouched
    CHKS 1, 26, "r2 t"
    ; An element source: item := source[2]
    ASSIGN declR1, K_RECORD, 0, 22, 2, 0
    CHKW 2, 0, 12
    CHKS 2, 2, "r2 s"
    DIFF 0, 24, 2, 2
    FREE declAR, K_ARRAY, 0
    FREE declAR, K_ARRAY, 1
    FREE declR1, K_RECORD, 2
    EMPTY
    TEND

; A static array of strings
tStringArray:
    NEW 0, 12
    HDR 0, 0, 1, 3, 2
    STR 0, 6, "first"
    STR 0, 8, ""
    STR 0, 10, "third"
    NEW 1, 12
    HDR 1, 0, 1, 3, 2
    STR 1, 6, "1"
    STR 1, 8, "2"
    STR 1, 10, "3"
    ASSIGN declS3, K_ARRAY, 0, 0, 1, 0
    CHKS 1, 6, "first"
    CHKS 1, 8, ""
    CHKS 1, 10, "third"
    DIFF 0, 6, 1, 6
    DIFF 0, 8, 1, 8
    DIFF 0, 10, 1, 10
    SETC 0, 10, 1, 'T'
    CHKS 1, 10, "third"
    FREE declS3, K_ARRAY, 0
    FREE declS3, K_ARRAY, 1
    EMPTY
    TEND

; An array of arrays of strings, whole and as an element target
tArrayArrays:
    NEW 0, 30               ; The source
    HDR 0, 0, 1, 2, 12
    HDR 0, 6, 1, 3, 2
    STR 0, 12, "a11"
    STR 0, 14, "a12"
    STR 0, 16, "a13"
    HDR 0, 18, 1, 3, 2
    STR 0, 24, "a21"
    STR 0, 26, "a22"
    STR 0, 28, "a23"
    NEW 1, 30               ; The target
    HDR 1, 0, 1, 2, 12
    HDR 1, 6, 1, 3, 2
    STR 1, 12, "b11"
    STR 1, 14, "b12"
    STR 1, 16, "b13"
    HDR 1, 18, 1, 3, 2
    STR 1, 24, "b21"
    STR 1, 26, "b22"
    STR 1, 28, "b23"
    ASSIGN declAA, K_ARRAY, 0, 0, 1, 0
    CHKW 1, 6, 1
    CHKW 1, 8, 3
    CHKW 1, 10, 2
    CHKS 1, 12, "a11"
    CHKS 1, 14, "a12"
    CHKS 1, 16, "a13"
    CHKW 1, 18, 1
    CHKW 1, 20, 3
    CHKW 1, 22, 2
    CHKS 1, 24, "a21"
    CHKS 1, 26, "a22"
    CHKS 1, 28, "a23"
    DIFF 0, 12, 1, 12
    DIFF 0, 28, 1, 28
    SETC 0, 24, 3, '9'
    CHKS 1, 24, "a21"
    ; target[2] := source[1]
    ASSIGN declS3, K_ARRAY, 0, 6, 1, 18
    CHKS 1, 24, "a11"
    CHKS 1, 26, "a12"
    CHKS 1, 28, "a13"
    CHKS 1, 12, "a11"
    DIFF 1, 12, 1, 24
    FREE declAA, K_ARRAY, 0
    FREE declAA, K_ARRAY, 1
    EMPTY
    TEND

; A static array of Integers
tScalarArray:
    NEW 0, 14
    HDR 0, 0, 1, 4, 2
    WORD 0, 6, 1
    WORD 0, 8, 2
    WORD 0, 10, 3
    WORD 0, 12, 4
    NEW 1, 14
    HDR 1, 0, 1, 4, 2
    WORD 1, 6, $ffff
    WORD 1, 12, $ffff
    ASSIGN declAI, K_ARRAY, 0, 0, 1, 0
    CHKW 1, 6, 1
    CHKW 1, 8, 2
    CHKW 1, 10, 3
    CHKW 1, 12, 4
    WORD 0, 8, 22
    CHKW 1, 8, 2
    FREE declAI, K_ARRAY, 0
    FREE declAI, K_ARRAY, 1
    EMPTY
    TEND

; A dynamic array of strings, assigned to one that is longer. The target
; gets a new block of the source's length.
tDynLonger:
    NEW 0, 10               ; The source, 2 elements
    HDR 0, 0, 0, 1, 2
    STR 0, 6, "d0"
    STR 0, 8, "d1"
    NEW 1, 14               ; The target, 4
    HDR 1, 0, 0, 3, 2
    STR 1, 6, "e0"
    STR 1, 8, "e1"
    STR 1, 10, "e2"
    STR 1, 12, "e3"
    ASSIGN declDS, K_DYNAMIC, 0, 0, 1, 0
    DIFFV 0, 1
    CHKW 1, 0, 0
    CHKW 1, 2, 1
    CHKW 1, 4, 2
    CHKS 1, 6, "d0"
    CHKS 1, 8, "d1"
    DIFF 0, 6, 1, 6
    DIFF 0, 8, 1, 8
    SETC 0, 6, 1, 'x'
    CHKS 1, 6, "d0"
    FREE declDS, K_ARRAY, 0
    FREE declDS, K_ARRAY, 1
    EMPTY
    TEND

; A dynamic array of strings, assigned to one that is shorter
tDynShorter:
    NEW 0, 12               ; The source, 3 elements
    HDR 0, 0, 0, 2, 2
    STR 0, 6, "s0"
    STR 0, 8, "s1"
    STR 0, 10, "s2"
    NEW 1, 8                ; The target, 1
    HDR 1, 0, 0, 0, 2
    STR 1, 6, "t0"
    ASSIGN declDS, K_DYNAMIC, 0, 0, 1, 0
    DIFFV 0, 1
    CHKW 1, 2, 2
    CHKS 1, 6, "s0"
    CHKS 1, 8, "s1"
    CHKS 1, 10, "s2"
    DIFF 0, 10, 1, 10
    FREE declDS, K_ARRAY, 0
    FREE declDS, K_ARRAY, 1
    EMPTY
    TEND

; Empty dynamic arrays (0..-1): an empty source empties the target, and
; an empty target takes a source with elements
tDynEmpty:
    NEW 0, 6                ; Empty
    HDR 0, 0, 0, $ffff, 2
    NEW 1, 10               ; 2 elements
    HDR 1, 0, 0, 1, 2
    STR 1, 6, "gone"
    STR 1, 8, "too"
    NEW 2, 8                ; 1 element
    HDR 2, 0, 0, 0, 2
    STR 2, 6, "kept"
    ASSIGN declDS, K_DYNAMIC, 0, 0, 1, 0
    DIFFV 0, 1
    CHKW 1, 0, 0
    CHKW 1, 2, $ffff
    CHKW 1, 4, 2
    ASSIGN declDS, K_DYNAMIC, 2, 0, 1, 0
    DIFFV 1, 2
    CHKW 1, 2, 0
    CHKS 1, 6, "kept"
    DIFF 1, 6, 2, 6
    FREE declDS, K_ARRAY, 0
    FREE declDS, K_ARRAY, 1
    FREE declDS, K_ARRAY, 2
    EMPTY
    TEND

; A dynamic array of records
tDynRecords:
    NEW 0, 22               ; The source, 2 records
    HDR 0, 0, 0, 1, 8
    WORD 0, 6, 1
    STR 0, 8, "p s"
    STR 0, 10, "p t"
    WORD 0, 14, 2
    STR 0, 16, "q s"
    STR 0, 18, "q t"
    NEW 1, 14               ; The target, 1
    HDR 1, 0, 0, 0, 8
    STR 1, 8, "old s"
    STR 1, 10, "old t"
    ASSIGN declDR, K_DYNAMIC, 0, 0, 1, 0
    DIFFV 0, 1
    CHKW 1, 2, 1
    CHKW 1, 4, 8
    CHKW 1, 6, 1
    CHKS 1, 8, "p s"
    CHKS 1, 10, "p t"
    CHKW 1, 14, 2
    CHKS 1, 16, "q s"
    CHKS 1, 18, "q t"
    DIFF 0, 8, 1, 8
    DIFF 0, 18, 1, 18
    FREE declDR, K_ARRAY, 0
    FREE declDR, K_ARRAY, 1
    EMPTY
    TEND

; A dynamic array of Integers
tDynScalar:
    NEW 0, 12               ; 3 elements
    HDR 0, 0, 0, 2, 2
    WORD 0, 6, 100
    WORD 0, 8, 200
    WORD 0, 10, 300
    NEW 1, 6                ; Empty
    HDR 1, 0, 0, $ffff, 2
    ASSIGN declDI, K_DYNAMIC, 0, 0, 1, 0
    DIFFV 0, 1
    CHKW 1, 2, 2
    CHKW 1, 6, 100
    CHKW 1, 8, 200
    CHKW 1, 10, 300
    WORD 0, 8, 0
    CHKW 1, 8, 200
    FREE declDI, K_ARRAY, 0
    FREE declDI, K_ARRAY, 1
    EMPTY
    TEND

; r := r does nothing. A clone would mark the file as a copy, as it does
; when the two differ.
tSelfRecord:
    NEW 0, 6
    WORD 0, 0, 5
    ASSIGN declFR, K_RECORD, 0, 0, 0, 0
    CHKB 0, 5, 0
    CHKW 0, 0, 5
    NEW 1, 6
    ASSIGN declFR, K_RECORD, 0, 0, 1, 0
    CHKB 1, 5, 1            ; The clone marks it
    CHKW 1, 0, 5
    ; And a record of strings keeps them
    NEW 2, 24
    WORD 2, 0, 3
    STR 2, 4, "self s"
    STR 2, 6, "self t"
    HDR 2, 10, 1, 3, 2
    STR 2, 16, "x"
    STR 2, 18, "y"
    STR 2, 20, "z"
    STR 2, 22, "self"
    ASSIGN declR2, K_RECORD, 2, 0, 2, 0
    CHKW 2, 0, 3
    CHKS 2, 4, "self s"
    CHKS 2, 6, "self t"
    CHKS 2, 18, "y"
    CHKS 2, 22, "self"
    FREE declFR, K_RECORD, 0
    FREE declFR, K_RECORD, 1
    FREE declR2, K_RECORD, 2
    EMPTY
    TEND

; a := a does nothing for a static array
tSelfStatic:
    NEW 0, 14
    HDR 0, 0, 1, 2, 4
    ASSIGN declSF, K_ARRAY, 0, 0, 0, 0
    CHKB 0, 9, 0
    CHKB 0, 13, 0
    NEW 1, 14
    HDR 1, 0, 1, 2, 4
    ASSIGN declSF, K_ARRAY, 0, 0, 1, 0
    CHKB 1, 9, 1
    CHKB 1, 13, 1
    NEW 2, 12
    HDR 2, 0, 1, 3, 2
    STR 2, 6, "s1"
    STR 2, 8, "s2"
    STR 2, 10, "s3"
    ASSIGN declS3, K_ARRAY, 2, 0, 2, 0
    CHKS 2, 6, "s1"
    CHKS 2, 10, "s3"
    FREE declSF, K_ARRAY, 0
    FREE declSF, K_ARRAY, 1
    FREE declS3, K_ARRAY, 2
    EMPTY
    TEND

; d := d does nothing for a dynamic array: it keeps its block
tSelfDynamic:
    NEW 0, 14
    HDR 0, 0, 0, 1, 4
    KEEP 0
    ASSIGN declDF, K_DYNAMIC, 0, 0, 0, 0
    KEPT 0
    CHKB 0, 9, 0
    CHKB 0, 13, 0
    NEW 1, 6
    HDR 1, 0, 0, $ffff, 4
    ASSIGN declDF, K_DYNAMIC, 0, 0, 1, 0
    CHKW 1, 2, 1
    CHKB 1, 9, 1
    CHKB 1, 13, 1
    NEW 2, 10
    HDR 2, 0, 0, 1, 2
    STR 2, 6, "keep 0"
    STR 2, 8, "keep 1"
    KEEP 2
    ASSIGN declDS, K_DYNAMIC, 2, 0, 2, 0
    KEPT 2
    CHKS 2, 6, "keep 0"
    CHKS 2, 8, "keep 1"
    FREE declDF, K_ARRAY, 0
    FREE declDF, K_ARRAY, 1
    FREE declDS, K_ARRAY, 2
    EMPTY
    TEND
