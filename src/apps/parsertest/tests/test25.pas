(* Test 25 - Multiplying operators group to the left
D:DECL-TYPE test
  T:TYPE-PROGRAM
  S:STMT-BLOCK
    D:DECL-USES system
      T:TYPE-UNIT
    D:DECL-VARIABLE i
      T:TYPE-INTEGER
    D:DECL-VARIABLE j
      T:TYPE-INTEGER
    D:DECL-VARIABLE k
      T:TYPE-INTEGER
    D:DECL-VARIABLE b
      T:TYPE-BOOLEAN
    S:STMT-EXPR
      E:EXPR-ASSIGN
        Left:EXPR-NAME i
        Right:EXPR-ADD
          Left:EXPR-SUB
            Left:EXPR-BYTE-LITERAL 7
            Right:EXPR-MUL
              Left:EXPR-DIVINT
                Left:EXPR-BYTE-LITERAL 18
                Right:EXPR-BYTE-LITERAL 8
              Right:EXPR-BYTE-LITERAL 4
          Right:EXPR-BYTE-LITERAL 6
    S:STMT-EXPR
      E:EXPR-ASSIGN
        Left:EXPR-NAME j
        Right:EXPR-MOD
          Left:EXPR-DIVINT
            Left:EXPR-MUL
              Left:EXPR-NAME i
              Right:EXPR-NAME j
            Right:EXPR-NAME k
          Right:EXPR-BYTE-LITERAL 3
    S:STMT-EXPR
      E:EXPR-ASSIGN
        Left:EXPR-NAME k
        Right:EXPR-BITWISE-OR
          Left:EXPR-BITWISE-AND
            Left:EXPR-NAME i
            Right:EXPR-NAME j
          Right:EXPR-NAME k
    S:STMT-EXPR
      E:EXPR-ASSIGN
        Left:EXPR-NAME b
        Right:EXPR-AND
          Left:EXPR-AND
            Left:EXPR-NAME b
            Right:EXPR-NAME b
          Right:EXPR-NAME b
*)

// Operators of equal precedence group to the left (issue 25):
// 24 Div 8 * 4 is (24 Div 8) * 4, not 24 Div (8 * 4).

Program Test;

Var
    i, j, k : Integer;
    b : Boolean;

Begin
    i := 7 - 24 Div 8 * 4 + 6;
    j := i * j Div k Mod 3;
    k := i & j ! k;
    b := b And b And b;
End.
