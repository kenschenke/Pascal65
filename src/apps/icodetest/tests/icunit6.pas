// A unit with constants for icode test 51.

Unit IcUnit6;

Interface

Const
  UnitByte = 7;
  UnitStr = 'unit';

Var
  UnitTotal : Integer;

Procedure UnitShow;

Implementation

Const
  ImplWord = 300;

Procedure UnitShow;
Begin
  UnitTotal := UnitByte + ImplWord;
  Writeln(UnitStr);
End;

End.
