;
; tokenLists.s
; Ken Schenke (kenschenke@gmail.com)
; 
; Copyright (c) 2026
; Use of this source code is governed by an MIT-style
; license that can be found in the LICENSE file or at
; https://opensource.org/licenses/MIT
;
; Token lists used to check and resynchronize the parser

.include "tokenizer.inc"

.export tlAddOps, tlCaseLabelStart, tlColon, tlColonEqual, tlDeclarationFollow
.export tlDeclarationStart, tlDO, tlEND, tlEnumConstFollow, tlEnumConstStart
.export tlExpressionFollow, tlExpressionStart, tlFieldDeclFollow
.export tlFormalParmsFollow, tlFuncIdFollow, tlGlobalDirectives, tlHeaderFollow
.export tlIdentifierFollow, tlIdentifierStart, tlIndexFollow
.export tlIndexListFollow, tlIndexStart, tlMulOps, tlOF, tlProcFuncStart
.export tlProgProcIdFollow, tlProgramEnd, tlRelOps, tlStatementStart
.export tlStatementFollow, tlStatementListNotAllowed, tlSublistFollow
.export tlSubrangeLimitFollow, tlTHEN, tlTODOWNTO, tlUnaryOps

.data

tlAddOps: .byte tcPlus, tcMinus, tcOR, tcXOR, tcLShift, tcRShift, tcDummy
tlCaseLabelStart: .byte tcIdentifier, tcNumber, tcPlus, tcMinus, tcString, tcDummy
tlColon: .byte tcColon, tcDummy
tlColonEqual: .byte tcColonEqual, tcDummy
; Implementation ends a unit's interface and End its implementation, and
; either may end with any section, not just a routine. Without them the
; resync at the end of a Const, Type, Var or Uses section skipped them as
; unexpected tokens.
tlDeclarationFollow: .byte tcSemicolon, tcIdentifier, tcIMPLEMENTATION
                     .byte tcEND, tcDummy
tlDeclarationStart: .byte tcCONST, tcTYPE, tcVAR, tcPROCEDURE, tcFUNCTION, tcDummy
tlDO: .byte tcDO, tcDummy
tlEND: .byte tcEND, tcDummy
tlEnumConstFollow: .byte tcComma, tcIdentifier, tcRParen, tcSemicolon, tcDummy
tlEnumConstStart: .byte tcIdentifier, tcDummy
tlExpressionFollow: .byte tcComma, tcRParen, tcRBracket, tcColon, tcTHEN, tcTO, tcDOWNTO, tcDO, tcOF, tcDummy
tlExpressionStart: .byte tcPlus, tcMinus, tcIdentifier, tcNumber, tcString, tcNOT, tcLParen, tcAt, tcDummy
tlFieldDeclFollow: .byte tcSemicolon, tcIdentifier, tcEND, tcDummy
tlFormalParmsFollow: .byte tcRParen, tcSemicolon, tcDummy
tlFuncIdFollow: .byte tcLParen, tcColon, tcSemicolon, tcDummy
tlGlobalDirectives: .byte tcSTACKSIZE, tcSTATICRUNTIME, tcDYNAMICRUNTIME
                    .byte tcOVERLAY, tcDummy
tlHeaderFollow: .byte tcSemicolon, tcDummy
tlIdentifierFollow: .byte tcComma, tcIdentifier, tcColon, tcSemicolon, tcDummy
tlIdentifierStart: .byte tcIdentifier, tcDummy
tlIndexFollow: .byte tcComma, tcRBracket, tcOF, tcSemicolon, tcDummy
tlIndexListFollow: .byte tcOF, tcIdentifier, tcLParen, tcARRAY, tcRECORD
                   .byte tcPlus, tcMinus, tcNumber, tcString, tcSemicolon, tcDummy
tlIndexStart: .byte tcIdentifier, tcNumber, tcString, tcLParen, tcPlus, tcMinus, tcDummy
tlMulOps: .byte tcStar, tcSlash, tcDIV, tcMOD, tcAND, tcAmpersand, tcBang, tcDummy
tlOF: .byte tcOF, tcDummy
tlProcFuncStart: .byte tcPROCEDURE, tcFUNCTION, tcDummy
tlProgProcIdFollow: .byte tcLParen, tcColon, tcSemicolon, tcDummy
tlProgramEnd: .byte tcPeriod, tcDummy
tlRelOps: .byte tcEqual, tcNe, tcLt, tcGt, tcLe, tcGe, tcDummy
tlStatementStart: .byte tcBEGIN, tcCASE, tcFOR, tcIF, tcREPEAT, tcWHILE
    .byte tcIdentifier, tcDummy
tlStatementFollow: .byte tcSemicolon, tcPeriod, tcEND, tcELSE, tcUNTIL, tcDummy
tlStatementListNotAllowed: .byte tcELSE, tcDummy
tlSublistFollow: .byte tcColon, tcDummy
tlSubrangeLimitFollow: .byte tcDotDot, tcIdentifier, tcPlus, tcMinus, tcString
                       .byte tcRBracket, tcComma, tcSemicolon, tcOF, tcDummy
tlTHEN: .byte tcTHEN, tcDummy
tlTODOWNTO: .byte tcTO, tcDOWNTO, tcDummy
tlUnaryOps: .byte tcPlus, tcMinus, tcDummy
