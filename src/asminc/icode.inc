
ICODE_BASE = $4000

icodeWrite = ICODE_BASE
icodeFileErase = ICODE_BASE + 3
setIcodeUnitsList = ICODE_BASE + 6
getIcodeRuntimeFeatures = ICODE_BASE + 9
setIcodeRuntimeMode = ICODE_BASE + 12   ; RT_MODE_* (asm.inc) in A
setIcodeStackSize = ICODE_BASE + 15     ; runtime stack size in A/X
setIcodeGlobalSlots = ICODE_BASE + 18   ; the program's level 1 slots in A/X

; Each module has its own icode file: the program's is "zztmpicode" and a
; Pascal unit's is ICODE_UNIT_PREFIX and the unit's name, both written by
; one compile. A file starts with a header, then the imports and frames
; tables, then the instructions. The last instruction is EOM. Words are
; low byte first.
;
;    ICODE_MAGIC0, ICODE_MAGIC1, ICODE_VERSION
;    ICODE_KIND_*
;    runtime mode (RT_MODE_* in asm.inc)
;    runtime stack size (2 bytes)
;    the module's own level 1 slots (2 bytes)
;    length of the module's name, then the name (no terminating zero)
;
; The imports table (icodeImports.s): a count byte, then each library and
; Pascal unit the module uses, in the units list's order. The program
; lists every one in the list; a unit, those its Uses name, and System:
;
;    ICODE_IMPORT_LIBRARY, then the library as the object file lists it
;    (linker.inc): its name, a word with its slot count, then each slot's
;    kind (OBJLIB_*)
;    ICODE_IMPORT_UNIT, then the unit's name. Its code is in its own file.
;    ICODE_IMPORT_TPU, then the unit's name: a unit loaded from its TPU
;    (tpuload.s), whose code is the TPU's icode section
;
; The frames table (icodeFrames.s) follows: a count byte, then each unit
; or library with level 1 slots that the module imports, in the order the
; startup pushes them:
;
;    its name, then its slot count (2 bytes)
;
; A variable operand's frame is 0 for the module's own, or its number in
; the frames table, from 1.
;
; A name is its length in a byte, then that many characters.
;
; Code reaches another module's entry, a library slot or a unit's init
; block, routine or variable, by the label "name.N": the module's name and
; the entry's number in decimal (icodeExports.s in icodeasm). No other
; label has a period.
;
; The runtime features (RTF_* in asm.inc) are known only once the code is
; written, so they are EOM's operand. Code generation ORs the modules'.
;
; An overlay unit's (plans/overlays.md) file has ICODE_KIND_OVERLAY. Code
; outside it reaches it through the runtime's overlay manager: a JSR to one
; of its routines has ICODE_CALL_OVERLAY as its third operand, and the
; program's startup calls its init block with OIC, not UIC. PRP of one of
; its routines, anywhere, has ICODE_CALL_OVERLAY too: its address is a
; thunk the overlay manager makes (ovlmgr.inc in linkerasm). Code
; generation makes the overlay's number the import "name.ovl".
ICODE_MAGIC0 = $49      ; "IC", as numbers so no charmap changes them
ICODE_MAGIC1 = $43
ICODE_VERSION = 7
ICODE_HDR_SLOTS = 7     ; the header's offset of the level 1 slots
ICODE_KIND_PROGRAM = 0
ICODE_KIND_UNIT = 1
ICODE_KIND_OVERLAY = 2  ; an overlay unit
; JSR's third operand: the kind of routine it calls
ICODE_CALL_PASCAL = 0   ; a routine of the module, or of a resident unit
ICODE_CALL_LIBRARY = 1  ; a library's routine
ICODE_CALL_OVERLAY = 2  ; an overlay unit's routine, from outside the unit
ICODE_IMPORT_LIBRARY = 1
ICODE_IMPORT_UNIT = 2
ICODE_IMPORT_TPU = 3
ICODE_MAX_NAME = 23     ; NAMELEN (ast.inc) less the terminating zero
.define ICODE_UNIT_PREFIX "zzi"  ; a unit's icode file: this, then its name

LOCALVARS_RECORD = 2
LOCALVARS_DEL    = 1
LOCALVARS_FILE   = 4
LOCALVARS_ARRAY  = 5
LOCALVARS_STRING = 3

ARRAYDECL_SCALAR = 0
ARRAYDECL_REAL   = 1
ARRAYDECL_RECORD = 2
ARRAYDECL_STRING = 3
ARRAYDECL_FILE   = 4
ARRAYDECL_ARRAY  = 5
; Added to DCA's kind for a dynamic array (assignDecl in the runtime's decl.s)
ASSIGN_DYNAMIC   = $80

MAX_NUM_PARAMS   = 15

END_OF_PARAMS    = 127

; Literal operand types
IC_CHR          = $11  ; 0001 0001 : PETSCII character
IC_IBU          = $12  ; 0001 0010 : Unsigned 8-bit integer
IC_IBS          = $13  ; 0001 0011 : Signed 8-bit integer
IC_BOO          = $14  ; 0001 0100 : Boolean (1 byte)
IC_IWU          = $15  ; 0001 0101 : Unsigned 16-bit integer
IC_IWS          = $16  ; 0001 0110 : Signed 16-bit integer
IC_ILU          = $17  ; 0001 0111 : Unsigned 32-bit integer
IC_ILS          = $18  ; 0001 1000 : Signed 32-bit integer
IC_FLT          = $19  ; 0001 1001 : Real number
IC_STR          = $1a  ; 0001 1010 : String
; A String constant's value: a string literal whose first byte is its
; length, so its address is a String's (a length, then the characters).
; In the file, as STR, the length (the String's plus 1) and the bytes.
IC_PST          = $1c  ; 0001 1100 : String constant

; Variable operand types. The operand is the variable's type, its level,
; its offset and its frame: 0 for the module's own, or the number of a
; unit's in the frames table, from 1. A level 1 offset counts from the
; frame's first slot (icodeFrames.s).
IC_VDR          = $f1  ; 1111 0001  direct read
IC_VDW          = $f2  ; 1111 0010  direct write
IC_VVR          = $f3  ; 1111 0011  var (by ref) read
IC_VVW          = $f4  ; 1111 0100  var (by ref) write

; Non-literal operand types
IC_LBL          = $1b  ; 0001 1011
IC_RET          = $1d  ; 0001 1101  memory address of return value

; These instructions take no operands
IC_AND          = $01  ; 0000 0001
IC_ORA          = $02  ; 0000 0010
IC_ONL          = $03  ; 0000 0011
IC_ROU          = $04  ; 0000 0100  round
IC_TRU          = $05  ; 0000 0101  trunc
IC_POP          = $06  ; 0000 0110  pop (discard) value from runtime stack
IC_DEL          = $07  ; 0000 0111  pop and free memory address off rt stack
IC_CNL          = $08  ; 0000 1000  clear input to new line character
IC_NOT          = $09  ; 0000 1001  replace top of runtime stack with logical not
IC_SSR          = $0a  ; 0000 1010  string subscript read
IC_SSW          = $0b  ; 0000 1011  string subscript write
IC_FSO          = $0c  ; 0000 1100  flush string output
IC_DEF          = $0d  ; 0000 1101  pop and free a file handle and close file
IC_JRP          = $0e  ; 0000 1110  call a routine from a pointer on the stack
IC_RTS          = $0f  ; 0000 1111  return from a routine using the stack frame return addr
IC_UIR          = $10  ; 0001 0000  return from a unit's init block (see UIC)

; These instructions take one operand
IC_MASK_UNARY   = $20  ; 0010 0000
IC_DIR          = $21  ; 0010 0001  1:label of the record's declaration block
IC_NEG          = $22  ; 0010 0010  1:type
IC_ABS          = $23  ; 0010 0011  1:type
IC_PPF          = $24  ; 0010 0100  1:label
IC_DIA          = $25  ; 0010 0101  1:label of the array's declaration block
IC_INP          = $26  ; 0010 0110  1:type
IC_PSH          = $27  ; 0010 0111  1:type
IC_PRE          = $28  ; 0010 1000  1:type
IC_SUC          = $29  ; 0010 1001  1:type
IC_OUT          = $2a  ; 0010 1010  1:type
IC_NEW          = $2b  ; 0010 1011  1:size  allocate heap for recs/arrays
IC_ARR          = $2c  ; 0010 1100  1:label for array init structures
IC_SST          = $2d  ; 0010 1101  1:pointer to string literal (or 0 for empty)
IC_LOC          = $2e  ; 0010 1110  1:label (define location)
IC_BRA          = $2f  ; 0010 1111  1:label
IC_BIT          = $30  ; 0011 0000  1:label
IC_BIF          = $31  ; 0011 0001  1:label
IC_LIN          = $32  ; 0011 0010  1:line number
IC_AIX          = $33  ; 0011 0011  1:indexType
                       ; address of array on stack (under index), address of elem left on stack
IC_BWC          = $34  ; 0011 0100  1:type (bitwise complement)
IC_SQR          = $35  ; 0011 0101  1:type
IC_CPY          = $36  ; 0011 0110  1:size -- clone memory at top of stack and replace
IC_SCV          = $37  ; 0011 0111  1:type -- string convert for routine parameters
IC_ASF          = $38  ; 0011 1000  1:routineLevel - activate stack frame
IC_SSP          = $39  ; 0011 1001  1:label - store stack pointer at label
IC_MEM          = $3a  ; 0011 1010  1:type
IC_SAL          = $3b  ; 0011 1011  1:label of the array declaration block
                       ; variable ref of the array under the new length
                       ; (LongInt) on stack - set array length
IC_UIC          = $3c  ; 0011 1100  1:label - call a unit's init block, which
                       ; pushes the unit's variables (no stack frame)
IC_EOM          = $3d  ; 0011 1101  1:runtime features (RTF_*) - end of module
IC_OIC          = $3e  ; 0011 1110  1:label - call an overlay unit's init
                       ; block through the overlay manager (as UIC)

; These instructions take two operands
IC_MASK_BINARY  = $40  ; 0100 0000
IC_SET          = $41  ; 0100 0001  1:varType, 2:rightType (value on stack, then variable)
IC_MOD          = $42  ; 0100 0010  1:leftType, 2:rightType (values on stack)
IC_DIV          = $43  ; 0100 0011  1:leftType, 2:rightType
IC_GRT          = $44  ; 0100 0100  1:leftType, 2:rightType
IC_GTE          = $45  ; 0100 0101  1:leftType, 2:rightType
IC_LST          = $46  ; 0100 0110  1:leftType, 2:rightType
IC_LSE          = $47  ; 0100 0111  1:leftType, 2:rightType
IC_EQU          = $48  ; 0100 1000  1:leftType, 2:rightType
IC_NEQ          = $49  ; 0100 1001  1:leftType, 2:rightType
IC_CCT          = $4a  ; 0100 1010  1:leftType, 2:rightType concatenate
IC_PUF          = $4b  ; 0100 1011  1:routineLevel, 2:returnLabel -- push stack frame
IC_POF          = $4c  ; 0100 1100  1:isFunc, 2:isLibrary -- pop stack frame and return to caller
IC_DCC          = $4e  ; 0100 1110  1:label, 2:type - clone declaration (array or record)
IC_SFH          = $4f  ; 0100 1111  Set file handle 1:file handle 2:0/output 1/input
IC_CVI          = $50  ; 0101 0000  1:from type, 2:to type
IC_DCF          = $51  ; 0101 0001  1:label, 2:type - free declaration (array or record)
IC_DCA          = $52  ; 0101 0010  1:label, 2:kind - assign a record or array
                       ; (source, then target, on stack; RT_ASSIGNDECL)

; These instructions take three operands
IC_MASK_TRINARY = $80
IC_ADD          = $81  ; 1000 0001  1:leftType, 2:rightType, 3:resultType
IC_SUB          = $82  ; 1000 0010  1:leftType, 2:rightType, 3:resultType
IC_MUL          = $83  ; 1000 0011  1:leftType, 2:rightType, 3:resultType
IC_DVI          = $84  ; 1000 0100  1:leftType, 2:rightType, 3:resultType
IC_BWA          = $85  ; 1000 0101  1:leftType, 2:rightType, 3:resultType (bitwise and)
IC_BWO          = $86  ; 1000 0110  1:leftType, 2:rightType, 3:resultType (bitwise or)
IC_BSL          = $87  ; 1000 0111  1:leftType, 2:rightType, 3:resultType (bitwise left-shift)
IC_BSR          = $88  ; 1000 1000  1:leftType, 2:rightType, 3:resultType (bitwise right-shift)
IC_JSR          = $89  ; 1000 1001  1:routineLabel, 2:routineLevel, 3:ICODE_CALL_*
IC_PRP          = $8a  ; 1000 1010  1:routineLabel, 2:routineLevel, 3:ICODE_CALL_*
IC_BWX          = $8b  ; 1000 1011  1:leftType, 2:rightType, 3:resultType (bitwise xor)
IC_DAT          = $8c  ; 1000 1100  1:type, 2:label, 3:length - data segment
