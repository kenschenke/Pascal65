// A unit for unitconsts.pas: constants of each kind in its interface and
// its implementation, read in the unit and in the program, with a
// variable among them.

Unit UcUnit;

Interface

Const
    IByte = 201;
    IShort = -123;
    IInt = -12345;
    IWord = 45678;
    ILong = -123456;
    ICard = 12345678;
    IChar = 'k';
    IBool = True;
    IReal = 2.5;
    IStr = 'Interface';
    IEmpty = '';

Var
    uCount : Integer = 77;

Const
    IAfter = 300;

Function ImplOk : Boolean;
Function ImplStr : String;
Function ImplLong : LongInt;
Function IfaceSum : LongInt;

Implementation

Const
    PByte = 7;
    PInt = -500;
    PLong = 100000;
    PChar = 'z';
    PBool = False;
    PReal = 0.25;
    PStr = 'Impl';

Var
    priv : Word = 999;

// The implementation's constants of each kind
Function ImplOk : Boolean;
Var
    ok : Boolean;
Begin
    ok := (PByte = 7) And (PInt = -500) And (PLong = 100000);
    If PChar <> 'z' Then ok := False;
    If PBool Then ok := False;
    If PReal <> 0.25 Then ok := False;
    If Length(PStr) <> 4 Then ok := False;
    If priv <> 999 Then ok := False;
    ImplOk := ok;
End;

Function ImplStr : String;
Begin
    ImplStr := PStr + IStr;
End;

Function ImplLong : LongInt;
Begin
    ImplLong := PLong + PInt + PByte;
End;

// The interface's constants, read in the unit
Function IfaceSum : LongInt;
Begin
    IfaceSum := IByte + IShort + IAfter + uCount;
End;

End.
