// Error Test 27 - The address of a constant
//
// A constant has no slot: its value is written where it's read
// (plans/constslots.md Phase 2), so it has no address. @ of one is
// errInvalidIdentifierUsage, a routine's local one too. @ of a variable
// still checks.

Program ConstAddresses;

Const
    IntConst = 1234;
    StrConst = 'hello';
    CharConst = 'x';

Var
    i : Integer;
    s : String;
    pi : ^Integer;
    pw : ^Word;
    ps : ^String;
    pc : ^Char;

Procedure Local;
Const
    LocalConst = 1000;
Var
    pl : ^Word;
Begin
    pl := @LocalConst;          (* $ExpectError 37 *)
End;

Begin
    pi := @i;
    ps := @s;
    pw := @IntConst;            (* $ExpectError 37 *)
    ps := @StrConst;            (* $ExpectError 37 *)
    pc := @CharConst;           (* $ExpectError 37 *)
    i := IntConst;
    s := StrConst;
End.
