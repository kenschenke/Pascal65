// Error Test 24 - Casts by a type keyword
//
// A cast's type is the type it names wherever the cast is: an argument of
// a routine, Chr or Write, an operand or a comparison. A cast used as an
// argument once had no type, so Chr(Byte(w)) was errInvalidType and
// Write(Byte(w)) errIncompatibleTypes. Passing a cast to a smaller
// parameter warns as its type does.

Program KeywordCasts;

Var
    b : Byte;
    s : ShortInt;
    w : Word;
    i : Integer;
    c : Cardinal;
    l : LongInt;
    ch : Char;
    bool : Boolean;

Procedure TestByte(b1 : Byte); Begin End;
Procedure TestWord(w1 : Word); Begin End;
Procedure TestInteger(i1 : Integer); Begin End;
Procedure TestLongInt(l1 : LongInt); Begin End;
Procedure TestChar(c1 : Char); Begin End;
Procedure TestTwo(b1 : Byte; w1 : Word); Begin End;

Function AddOne(n : Byte) : Byte;
Begin
    AddOne := Byte(n + 1);
End;

Begin
    // Arguments
    TestByte(Byte(i));
    TestByte(Byte(l));
    TestWord(Word(i));
    TestInteger(Integer(w));
    TestLongInt(LongInt(c));
    TestTwo(Byte(i), Word(s));
    b := AddOne(Byte(w));
    ch := Chr(Byte(w));
    ch := Chr(Byte(i));
    TestChar(Chr(Byte(l)));
    Write(Byte(i));
    Writeln(Word(s), ' ', LongInt(c), ' ', ShortInt(b), ' ', Cardinal(i));

    // An argument's type is the cast's
    TestByte(Word(b));      (* $ExpectWarn 66 *)
    TestWord(LongInt(w));   (* $ExpectWarn 66 *)
    TestTwo(Integer(b), 1); (* $ExpectWarn 66 *)

    // Operands and comparisons
    w := Word(i) + w;
    i := Integer(b) * 2;
    bool := Byte(i) = b;
    bool := b < Byte(w);
    If Byte(l) > 3 Then b := 1;
End.
