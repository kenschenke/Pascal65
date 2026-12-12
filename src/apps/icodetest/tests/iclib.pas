// A library unit for icode tests 35, 39 and 52. It has no code of its own.

Unit IcLib;

Interface

Type
  Callback = Procedure;
  LibRec = Record
    a, b : Integer;
  End;
  LibArr = Array[1..3] Of Integer;

Var
  LibCount : Integer;
  LibCb : Callback;
  LibPt : LibRec;

Procedure LibProc(n : Integer);
Procedure LibVar(Var r : LibRec; Var a : LibArr);

Implementation Library

End.
