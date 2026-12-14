(* Test 26 - Lines of 120 characters, the longest a line can be
D:DECL-TYPE test
  T:TYPE-PROGRAM
  S:STMT-BLOCK
    D:DECL-USES system
      T:TYPE-UNIT
    D:DECL-CONST abcdefghijklmnopqrstuvw
      T:TYPE-STRING-VAR
      E:EXPR-STRING-LITERAL abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghi
    D:DECL-TYPE longprocedurenameof23ch
      T:TYPE-PROCEDURE
        param: s
          T:TYPE-STRING-VAR
      S:STMT-BLOCK
        S:STMT-EXPR
          E:EXPR-CALL
            Left:EXPR-NAME writeln
            Right:EXPR-ARG
              EXPR-NAME s
    S:STMT-EXPR
      E:EXPR-CALL
        Left:EXPR-NAME longprocedurenameof23ch
        Right:EXPR-ARG
          EXPR-STRING-LITERAL abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghij
*)

Program Test;

Const
  AbcdefghijklmnopqrstuvW = 'abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghi';

Procedure LongProcedureNameOf23Ch(s : String);
Begin
  Writeln(s);
End;

// This comment line is 120 characters long. This comment line is 120 characters long. This comment line is 120 characte
Begin
  LongProcedureNameOf23Ch('abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghij0123456789abcdefghij');
End.
