// Error Test 8 - Array assignment, parameters, return types and literals

Program TestArrayRules;

Type
    TDyn = Array Of Integer;
    TStat = Array[1..5] Of Integer;

Var
    d1, d2 : TDyn;
    a : Array Of Integer;
    db : Array Of Byte;
    s1, s2 : TStat;
    s3 : Array[1..5] Of Integer;
    s0 : Array[0..4] Of Integer;
    s6 : Array[1..6] Of Integer;
    sb : Array[1..5] Of Byte;
    sc : Array['a'..'e'] Of Integer;
    i : Integer;
    lit : Array Of Integer = (1, 2, 3, 4, 5, 6, 7);
    litd : TDyn = (10, 20);
    // Literals that fit the element type don't warn
    litb : Array[1..4] Of Byte = (0, 127, 128, 255);

Procedure TakeDyn(p : TDyn); Begin End;
Procedure TakeDynVar(Var p : TDyn); Begin End;
Procedure TakeStat(p : TStat); Begin End;
Procedure TakeStatVar(Var p : TStat); Begin End;
Procedure TakeOpen(p : Array Of Integer); Begin End;
Function RetInt : Integer; Begin RetInt := 1; End;
Function RetStat : TStat; Begin i := 1; (* $ExpectError 71 *) End;
Function RetDyn : TDyn; Begin i := 1; (* $ExpectError 71 *) End;

Begin
    // Element assignment is allowed
    d1[0] := 5;
    s1[1] := d1[0];
    d1[0] := s1[2];
    a[i] := lit[i] + litd[i];

    // So is whole-array assignment, with the same element type and,
    // if static, the same bounds. The declared type needn't match.
    d1 := d2;
    s1 := s2;
    a := d1;
    d1 := a;
    s1 := s3;
    s3 := s2;

    // Static to dynamic and dynamic to static
    s1 := d1;                   (* $ExpectError 72 *)
    d1 := s1;                   (* $ExpectError 72 *)
    a := s3;                    (* $ExpectError 72 *)

    // Different bounds or index types
    s1 := s0;                   (* $ExpectError 38 *)
    s1 := s6;                   (* $ExpectError 38 *)
    s6 := s1;                   (* $ExpectError 38 *)
    s1 := sc;                   (* $ExpectError 38 *)

    // Different element types
    s1 := sb;                   (* $ExpectError 38 *)
    d1 := db;                   (* $ExpectError 38 *)
    db := a;                    (* $ExpectError 38 *)

    // An array takes only an array
    s1 := i;                    (* $ExpectError 38 *)
    d1 := 5;                    (* $ExpectError 38 *)

    // Static and dynamic array arguments must match the parameter
    TakeDyn(d1);
    TakeDyn(a);
    TakeDynVar(d1);
    TakeStat(s1);
    TakeStatVar(s1);
    TakeOpen(d1);
    TakeDyn(s1);                (* $ExpectError 72 *)
    TakeDynVar(s1);             (* $ExpectError 72 *)
    TakeStat(d1);               (* $ExpectError 72 *)
    TakeStatVar(d1);            (* $ExpectError 72 *)
    TakeOpen(s1);               (* $ExpectError 72 *)
    i := RetInt;
End.
