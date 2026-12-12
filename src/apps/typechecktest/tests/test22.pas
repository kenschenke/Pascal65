(* Test 22 - A named constant wider than the variable it's added to
D:DECL-TYPE test
  T:TYPE-PROGRAM
  S:STMT-BLOCK
    D:DECL-USES system
      T:TYPE-UNIT
    D:DECL-CONST big
      T:TYPE-CARDINAL
      E:EXPR-DWORD-LITERAL ff80000 T:TYPE-LONGINT
    D:DECL-CONST small
      T:TYPE-BYTE
      E:EXPR-BYTE-LITERAL 5 T:TYPE-SHORTINT
    D:DECL-VARIABLE b
      T:TYPE-BYTE
    D:DECL-VARIABLE w
      T:TYPE-WORD
    D:DECL-VARIABLE c
      T:TYPE-CARDINAL
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-CARDINAL
        Left:EXPR-NAME c T:TYPE-CARDINAL
        Right:EXPR-ADD T:TYPE-CARDINAL
          Left:EXPR-NAME big T:TYPE-CARDINAL
          Right:EXPR-NAME w T:TYPE-WORD
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-CARDINAL
        Left:EXPR-NAME c T:TYPE-CARDINAL
        Right:EXPR-ADD T:TYPE-CARDINAL
          Left:EXPR-NAME w T:TYPE-WORD
          Right:EXPR-NAME big T:TYPE-CARDINAL
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-CARDINAL
        Left:EXPR-NAME c T:TYPE-CARDINAL
        Right:EXPR-SUB T:TYPE-CARDINAL
          Left:EXPR-NAME big T:TYPE-CARDINAL
          Right:EXPR-NAME w T:TYPE-WORD
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-BYTE
        Left:EXPR-NAME b T:TYPE-BYTE
        Right:EXPR-ADD T:TYPE-BYTE
          Left:EXPR-NAME b T:TYPE-BYTE
          Right:EXPR-NAME small T:TYPE-BYTE
*)

// A constant gives an operation with a variable the variable's type,
// widened if the constant is wider. A named constant was taken as size 0,
// so big + w was a Word and lost the upper bytes.

Program Test;

Const
    Big = $FF80000;
    Small = 5;

Var
    b : Byte;
    w : Word;
    c : Cardinal;

Begin
    c := Big + w;
    c := w + Big;
    c := Big - w;
    b := b + Small;
End.
