Program OvlRecur;

// Mutual recursion across overlays (plans/overlays.md Phase 5). OvlEv
// calls OvlOd, which calls OvlEv back through a routine pointer to a
// program function. Each call into an overlay unit takes an entry on
// the overlay manager's return stack (64 entries), and EvSum(50) takes
// 51 at its deepest. ovlfail.pas goes past the limit.

Uses OvlEv, OvlOd, OvlRc;

Var
    anyErrors : Boolean;
    errList : String;
    i : Integer;

Procedure Error(num : Integer);
Begin
    Writeln('OvlRecur (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

// Resident, so OvlRc's pointers may name them
Function ProgEven(n : Integer) : Boolean;
Begin
    ProgEven := IsEven(n);
End;

Function ProgSum(n : Integer) : Integer;
Begin
    ProgSum := EvSum(n);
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
    If Length(acc) < 150 Then acc := acc + 'ovlrecur:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    anyErrors := false;
    errList := '';

    Writeln('Running overlay recursion tests');

    rcEven := @ProgEven;
    rcSum := @ProgSum;

    If Not IsEven(40) Then Error(1);
    If IsEven(41) Then Error(2);
    If Not IsOdd(41) Then Error(3);
    If IsOdd(40) Then Error(4);

    // Each level checks its depth after its callee returns
    evDepth := 0;
    evMax := 0;
    If EvSum(50) <> 1275 Then Error(5);
    If evMax <> 26 Then Error(6);
    If evDepth <> 0 Then Error(7);

    // From OvlOd first
    If OdSum(9) <> 45 Then Error(8);

    // The return stack is empty again after each, so it never fills
    For i := 1 To 10 Do
        If EvSum(50) <> 1275 Then Error(9);
    If evDepth <> 0 Then Error(10);

    If anyErrors Then ReportFailure;
End.
