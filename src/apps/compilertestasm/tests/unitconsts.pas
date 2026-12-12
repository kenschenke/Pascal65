// A unit's constants (plans/constslots.md Phase 2). UcUnit, loaded from
// its TPU, has constants of each kind in its interface and its
// implementation. They have no slots: the program reads the interface's
// as the unit does, the unit reads its own, and the variables declared
// among them keep their values.

Program UnitConsts;

Uses UcUnit;

Const
    Local = 'prog';

Var
    anyErrors : Boolean;
    errList : String;
    s : String;
    n : LongInt;
    c : Char;
    r : Real;

Procedure Error(num : Integer);
Begin
    Writeln('UnitConsts (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

Function StrLen(t : String) : Integer;
Begin
    StrLen := Length(t);
End;

Procedure ReportFailure;
Var
    f : Text;
    acc : String;
Begin
    // Keep entries from earlier tests
    acc := '';
    Assign(f, 'testfailed');
    Reset(f);
    If IOResult = 0 Then Readln(f, acc);
    Close(f);
    If Length(acc) < 150 Then acc := acc + 'unitconsts:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    anyErrors := false;
    errList := '';

    // The interface's constants, read in the program
    If IByte <> 201 Then Error(1);
    If IShort <> -123 Then Error(2);
    If IInt <> -12345 Then Error(3);
    If IWord <> 45678 Then Error(4);
    If ILong <> -123456 Then Error(5);
    If ICard <> 12345678 Then Error(6);
    c := IChar;
    If c <> 'k' Then Error(7);
    If Not IBool Then Error(8);
    r := IReal;
    If r <> 2.5 Then Error(9);
    s := IStr;
    If s <> 'Interface' Then Error(10);
    If IStr[1] <> 'I' Then Error(11);
    If Length(IStr) <> 9 Then Error(12);
    If StrLen(IStr) <> 9 Then Error(13);
    s := IStr + Local;
    If s <> 'Interfaceprog' Then Error(14);
    If IEmpty <> '' Then Error(15);
    If IAfter <> 300 Then Error(16);
    n := IInt;
    n := n + ILong;
    If n <> -135801 Then Error(17);

    // The variable among them
    If uCount <> 77 Then Error(18);
    uCount := IAfter;
    If uCount <> 300 Then Error(19);

    // The unit reads its own
    If Not ImplOk Then Error(20);
    If ImplStr <> 'ImplInterface' Then Error(21);
    If ImplLong <> 99507 Then Error(22);
    If IfaceSum <> 678 Then Error(23);

    If anyErrors Then ReportFailure;
End.
