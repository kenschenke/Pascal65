
CH_EOF = $7f

TOKENIZER_BASE = $4000

tokenize = TOKENIZER_BASE

.include "linelen.inc"

; The longest identifier: a declaration's name (decl::name, NAMELEN in
; ast.inc) less its zero. A longer one is errIdentifierTooLong, and the
; tokenizer cuts it to this length.
MAX_IDENT_LENGTH = 23

; Tokenizer character codes
.enum
    ccLetter
    ccDigit
    ccSpecial
    ccQuote
    ccWhiteSpace
    ccDollar
    ccHash
    ccPercent
    ccEndOfFile
    ccError
.endenum

; Tokenizer codes
.enum
    tzDummy
    tzLineNum
    tzIdentifier
    tzToken
    tzReal
    tzChar
    tzString
    tzByte
    tzWord
    tzCardinal
.endenum

; Pascal token codes
.enum
    tcDummy
    tcIdentifier
    tcNumber
    tcString
    tcEndOfFile
    tcError

    tcBOOLEAN
    tcBYTE
    tcCARDINAL
    tcCHAR
    tcINTEGER
    tcLONGINT
    tcREAL
    tcSTRING
    tcSHORTINT
    tcWORD

    tcFALSE
    tcTRUE

    tcSTACKSIZE
    tcEXPECTERROR
    tcEXPECTWARN

    tcUpArrow
    tcStar
    tcLParen
    tcRParen
    tcMinus
    tcPlus
    tcEqual
    tcLBracket
    tcRBracket
    tcColon
    tcSemicolon
    tcLt
    tcGt
    tcComma
    tcPeriod
    tcSlash
    tcColonEqual
    tcLe
    tcGe
    tcNe
    tcDotDot
    tcBang
    tcAmpersand
    tcLShift
    tcRShift
    tcAt

    tcAND
    tcARRAY
    tcBEGIN
    tcCASE
    tcCONST
    tcDIV
    tcDO
    tcDOWNTO
    tcELSE
    tcEND
    tcFILE
    tcFOR
    tcFUNCTION
    tcGOTO
    tcIF
    tcIMPLEMENTATION
    tcIN
    tcINTERFACE
    tcLABEL
    tcMOD
    tcNIL
    tcNOT
    tcOF
    tcOR
    tcXOR
    tcPACKED
    tcPROCEDURE
    tcPROGRAM
    tcRECORD
    tcREPEAT
    tcSET
    tcTEXT
    tcTHEN
    tcTO
    tcTYPE
    tcUNIT
    tcUNTIL
    tcUSES
    tcVAR
    tcWHILE
    tcWITH

    ; Compiler directives without a parameter. They're last so adding them
    ; didn't change the codes of the tokens before them.
    tcSTATICRUNTIME
    tcDYNAMICRUNTIME
    ; Only a directive: "overlay" outside (* $ *) is an identifier
    ; (handleMultiLineComment in skipwhitespace.s)
    tcOVERLAY
.endenum

; Data Types
.enum
    tyDummy
    tyShortInt  ; -128..127
    tyByte      ; 0..255
    tyInteger   ; -32768..32767
    tyWord      ; 0..65535
    tyLongInt   ; -2147483648..2147483647
    tyCardinal  ; 0..4294967295
    tyReal
    tyCharacter
    tyString
.endenum
