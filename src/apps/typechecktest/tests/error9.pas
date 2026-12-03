// Error Test 9 - Forward declarations that don't match

Program TestForward;

Type
    TStat = Array[1..5] Of Integer;
    TOther = Array[1..6] Of Integer;
    Colors = (Red, Green, Blue);
    Shades = (Light, Dark);
    TRec1 = Record a : Integer; End;
    PRec1 = ^TRec1;
    Small = 1..10;
    Medium = 1..1000;

Var
    i : Integer;

Procedure Same(a : Integer; b : Char); Forward;
Function SameFunc(a : Integer) : Integer; Forward;
Procedure NoParams; Forward;
Procedure MoreParams(a : Integer); Forward;
Procedure FewerParams(a, b : Integer); Forward;
Procedure OtherType(a : Integer); Forward;
Procedure OtherArray(a : TStat); Forward;
Function RetStr : String; Forward;
Function RetColor : Colors; Forward;
Function RetPtr : PRec1; Forward;
Function RetReal : Integer; Forward;
Function RetEnum : Colors; Forward;
Function RetSub : Small; Forward;
Function RetChar(a : Integer) : Char; Forward;

Procedure Same(a : Integer; b : Char); Begin i := 1; End;
Function SameFunc(a : Integer) : Integer; Begin SameFunc := a; End;
Procedure NoParams; Begin i := 1; End;
Procedure MoreParams(a, b : Integer); Begin i := 1; (* $ExpectError 50 *) End;
Procedure FewerParams(a : Integer); Begin i := 1; (* $ExpectError 50 *) End;
Procedure OtherType(a : Char); Begin i := 1; (* $ExpectError 35 *) End;
Procedure OtherArray(a : TOther); Begin i := 1; (* $ExpectError 35 *) End;

// Return types
Function RetStr : String; Begin RetStr := 'a'; End;
Function RetColor : Colors; Begin RetColor := Red; End;
// A function can't return a record (error test 26), so RetPtr and RetSub
// stand in for the records these were
Function RetPtr : PRec1; Begin i := 1; End;
Function RetReal : Real; Begin i := 1; (* $ExpectError 35 *) End;
Function RetEnum : Shades; Begin i := 1; (* $ExpectError 35 *) End;
Function RetSub : Medium; Begin i := 1; (* $ExpectError 35 *) End;
Function RetChar(a : Integer) : Byte; Begin i := 1; (* $ExpectError 35 *) End;

// A routine without a forward declaration
Procedure NoForward(a : Integer); Begin i := 1; End;

Begin
    i := 0;
End.
