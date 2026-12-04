;;;
 ; decl.inc
 ; Ken Schenke (kenschenke@gmail.com)
 ;
 ; The script language of the declaration block tests (main.s, tests.s)
 ;
 ; Copyright (c) 2026
 ; Use of this source code is governed by an MIT-style
 ; license that can be found in the LICENSE file or at
 ; https://opensource.org/licenses/MIT
;;;

; Each test is a script of steps. A step is an opcode and its arguments.
; The heap and the runtime stack are set up fresh before each script.
;
; A script works on numbered variables (0 to NUM_VARS-1), each holding the
; address of a heap block, as a record or array variable's slot does. A
; place is a variable and an offset in its block: a field, an element, or
; a record or array stored inline in one.

OP_END = 0
OP_NEW = 1          ; var size.w
OP_WORD = 2         ; var off.w value.w
OP_STR = 3          ; var off.w "text" 0
OP_HDR = 4          ; var off.w low.w high.w elemsize.w
OP_ASSIGN = 5       ; decl.w kind srcvar srcoff.w tgtvar tgtoff.w
OP_CHKW = 6         ; var off.w value.w
OP_CHKB = 7         ; var off.w value
OP_CHKS = 8         ; var off.w "text" 0
OP_DIFF = 9         ; var off.w var off.w
OP_SETC = 10        ; var off.w index char
OP_FREE = 11        ; decl.w kind var
OP_KEEP = 12        ; var
OP_KEPT = 13        ; var
OP_EMPTY = 14
OP_DIFFV = 15       ; var var
NUM_OPS = 15

NUM_VARS = 8

; The kinds assignDecl takes (decl.s)
K_RECORD = 2
K_ARRAY = 5
K_DYNAMIC = $85

; Allocates a block of size bytes, fills it with zeros and puts its
; address in var
.macro NEW var, size
    .byte OP_NEW, var
    .word size
.endmacro

; Stores a word in var's block at off
.macro WORD var, off, value
    .byte OP_WORD, var
    .word off, value
.endmacro

; Makes a string (a length byte and its characters) in the heap and stores
; its address in var's block at off
.macro STR var, off, text
    .byte OP_STR, var
    .word off
    .byte text, 0
.endmacro

; Writes an array header in var's block at off
.macro HDR var, off, low, high, elemsize
    .byte OP_HDR, var
    .word off, low, high, elemsize
.endmacro

; Calls assignDecl with decl and kind. The source is var's block plus off.
; The target is too, for a record or a static array; for a dynamic array
; (K_DYNAMIC), it is var itself, the slot, and tgtoff must be 0. Checks
; that it pops both from the runtime stack.
.macro ASSIGN decl, kind, srcvar, srcoff, tgtvar, tgtoff
    .byte OP_ASSIGN
    .word decl
    .byte kind, srcvar
    .word srcoff
    .byte tgtvar
    .word tgtoff
.endmacro

; The word in var's block at off must be value
.macro CHKW var, off, value
    .byte OP_CHKW, var
    .word off, value
.endmacro

; The byte in var's block at off must be value
.macro CHKB var, off, value
    .byte OP_CHKB, var
    .word off
    .byte value
.endmacro

; The string whose address is in var's block at off must be text
.macro CHKS var, off, text
    .byte OP_CHKS, var
    .word off
    .byte text, 0
.endmacro

; The addresses in two places must differ: the target has its own copy
.macro DIFF var1, off1, var2, off2
    .byte OP_DIFF, var1
    .word off1
    .byte var2
    .word off2
.endmacro

; Changes character index (from 1) of the string whose address is in var's
; block at off
.macro SETC var, off, index, char
    .byte OP_SETC, var
    .word off
    .byte index, char
.endmacro

; Calls freeDecl (what the block owns, then the block) for var
.macro FREE decl, kind, var
    .byte OP_FREE
    .word decl
    .byte kind, var
.endmacro

; Remembers var's address, which KEPT then checks
.macro KEEP var
    .byte OP_KEEP, var
.endmacro

.macro KEPT var
    .byte OP_KEPT, var
.endmacro

; Two variables must hold different blocks
.macro DIFFV var1, var2
    .byte OP_DIFFV, var1, var2
.endmacro

; Every block must be freed: the MAT must be empty
.macro EMPTY
    .byte OP_EMPTY
.endmacro

.macro TEND
    .byte OP_END
.endmacro
