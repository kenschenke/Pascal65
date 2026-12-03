(* Test 21 - Record and array assignment
D:DECL-TYPE test
  T:TYPE-PROGRAM
  S:STMT-BLOCK
    D:DECL-USES system
      T:TYPE-UNIT
    D:DECL-TYPE point
      T:TYPE-RECORD
        D:DECL-TYPE x
          T:TYPE-INTEGER
        D:DECL-TYPE y
          T:TYPE-INTEGER
    D:DECL-TYPE line
      T:TYPE-RECORD
        D:DECL-TYPE a
          T:TYPE-RECORD
            D:DECL-TYPE x
              T:TYPE-INTEGER
            D:DECL-TYPE y
              T:TYPE-INTEGER
        D:DECL-TYPE b
          T:TYPE-RECORD
            D:DECL-TYPE x
              T:TYPE-INTEGER
            D:DECL-TYPE y
              T:TYPE-INTEGER
    D:DECL-TYPE row
      T:TYPE-ARRAY  1.. 3 OF TYPE-INTEGER
    D:DECL-VARIABLE p
      T:TYPE-RECORD
        D:DECL-TYPE x
          T:TYPE-INTEGER
        D:DECL-TYPE y
          T:TYPE-INTEGER
    D:DECL-VARIABLE q
      T:TYPE-RECORD
        D:DECL-TYPE x
          T:TYPE-INTEGER
        D:DECL-TYPE y
          T:TYPE-INTEGER
    D:DECL-VARIABLE l
      T:TYPE-RECORD
        D:DECL-TYPE a
          T:TYPE-RECORD
            D:DECL-TYPE x
              T:TYPE-INTEGER
            D:DECL-TYPE y
              T:TYPE-INTEGER
        D:DECL-TYPE b
          T:TYPE-RECORD
            D:DECL-TYPE x
              T:TYPE-INTEGER
            D:DECL-TYPE y
              T:TYPE-INTEGER
    D:DECL-VARIABLE pts
      T:TYPE-ARRAY  1.. 2 OF TYPE-DECLARED
    D:DECL-VARIABLE r1
      T:TYPE-ARRAY  1.. 3 OF TYPE-INTEGER
    D:DECL-VARIABLE r2
      T:TYPE-ARRAY  1.. 3 OF TYPE-INTEGER
    D:DECL-VARIABLE grid
      T:TYPE-ARRAY  1.. 2 OF TYPE-DECLARED
    D:DECL-VARIABLE d1
      T:TYPE-ARRAY DYNAMIC OF TYPE-INTEGER
    D:DECL-VARIABLE d2
      T:TYPE-ARRAY DYNAMIC OF TYPE-INTEGER
    D:DECL-VARIABLE pp
      T:TYPE-POINTER
        T:TYPE-DECLARED point
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-RECORD
        Left:EXPR-NAME p T:TYPE-RECORD
        Right:EXPR-NAME q T:TYPE-RECORD
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-RECORD
        Left:EXPR-FIELD T:TYPE-RECORD
          Left:EXPR-NAME l T:TYPE-RECORD
          Right:EXPR-NAME a T:TYPE-RECORD
        Right:EXPR-NAME p T:TYPE-RECORD
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-RECORD
        Left:EXPR-NAME q T:TYPE-RECORD
        Right:EXPR-FIELD T:TYPE-RECORD
          Left:EXPR-NAME l T:TYPE-RECORD
          Right:EXPR-NAME b T:TYPE-RECORD
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-RECORD
        Left:EXPR-SUBSCRIPT T:TYPE-RECORD
          Left:EXPR-NAME pts T:TYPE-ARRAY
          Right:EXPR-BYTE-LITERAL 1 T:TYPE-SHORTINT
        Right:EXPR-NAME p T:TYPE-RECORD
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-RECORD
        Left:EXPR-SUBSCRIPT T:TYPE-RECORD
          Left:EXPR-NAME pts T:TYPE-ARRAY
          Right:EXPR-BYTE-LITERAL 2 T:TYPE-SHORTINT
        Right:EXPR-SUBSCRIPT T:TYPE-RECORD
          Left:EXPR-NAME pts T:TYPE-ARRAY
          Right:EXPR-BYTE-LITERAL 1 T:TYPE-SHORTINT
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-ARRAY
        Left:EXPR-NAME r1 T:TYPE-ARRAY
        Right:EXPR-NAME r2 T:TYPE-ARRAY
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-ARRAY
        Left:EXPR-SUBSCRIPT T:TYPE-ARRAY
          Left:EXPR-NAME grid T:TYPE-ARRAY
          Right:EXPR-BYTE-LITERAL 1 T:TYPE-SHORTINT
        Right:EXPR-NAME r1 T:TYPE-ARRAY
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-ARRAY
        Left:EXPR-NAME r2 T:TYPE-ARRAY
        Right:EXPR-SUBSCRIPT T:TYPE-ARRAY
          Left:EXPR-NAME grid T:TYPE-ARRAY
          Right:EXPR-BYTE-LITERAL 2 T:TYPE-SHORTINT
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-ARRAY
        Left:EXPR-NAME d1 T:TYPE-ARRAY
        Right:EXPR-NAME d2 T:TYPE-ARRAY
    S:STMT-EXPR
      E:EXPR-ASSIGN
        Left:EXPR-NAME pp T:TYPE-POINTER
        Right:EXPR-ADDRESS-OF T:TYPE-ADDRESS
          Left:EXPR-NAME p T:TYPE-RECORD
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-RECORD
        Left:EXPR-POINTER T:TYPE-RECORD
          Left:EXPR-NAME pp T:TYPE-POINTER
        Right:EXPR-NAME q T:TYPE-RECORD
    S:STMT-EXPR
      E:EXPR-ASSIGN T:TYPE-RECORD
        Left:EXPR-NAME q T:TYPE-RECORD
        Right:EXPR-POINTER T:TYPE-RECORD
          Left:EXPR-NAME pp T:TYPE-POINTER
*)

Program Test;

Type
  Point = Record
    x, y : Integer;
  End;
  Line = Record
    a, b : Point;
  End;
  Row = Array[1..3] Of Integer;

Var
  p, q : Point;
  l : Line;
  pts : Array[1..2] Of Point;
  r1 : Row;
  r2 : Array[1..3] Of Integer;
  grid : Array[1..2] Of Row;
  d1, d2 : Array Of Integer;
  pp : ^Point;

Begin
  p := q;
  l.a := p;
  q := l.b;
  pts[1] := p;
  pts[2] := pts[1];
  r1 := r2;
  grid[1] := r1;
  r2 := grid[2];
  d1 := d2;
  pp := @p;
  pp^ := q;
  q := pp^;
End.
