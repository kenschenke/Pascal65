Program OvlRun;

// The first program with overlay units that runs (plans/overlays.md
// Phase 4). OvlRA and OvlRB are overlay units and OvlRR is resident.
// A call into an overlay unit from outside it goes through the runtime's
// overlay manager, which copies the unit's code into the window and, when
// the routine returns, puts the caller's overlay back. The startup runs
// each overlay unit's init block from its overlay.

Uses OvlRA, OvlRB, OvlRR;

Var
    anyErrors : Boolean;
    errList : String;
    i, n : Integer;
    s : String;

Procedure Error(num : Integer);
Begin
    Writeln('OvlRun (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

// A function that calls itself: the call names the function, not its
// result (the resolver once left it on the result, an undefined label)
Function Fact(n : Integer) : Integer;
Begin
    If n <= 1 Then Fact := 1 Else Fact := n * Fact(n - 1);
End;

// The same at level 2, in a function that calls itself too
Function Outer(n : Integer) : Integer;
    Function Inner(k : Integer) : Integer;
    Begin
        If k = 0 Then Inner := 0 Else Inner := 2 + Inner(k - 1);
    End;
Begin
    If n = 0 Then Outer := 0 Else Outer := Inner(n) + Outer(n - 1);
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
    If Length(acc) < 150 Then acc := acc + 'ovlrun:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    anyErrors := false;
    errList := '';

    Writeln('Running overlay tests');

    // The init blocks ran from their overlays
    If raCount <> 5 Then Error(1);
    If CompareStr(raName, 'alpha') <> 0 Then Error(2);
    If rbHits <> 100 Then Error(3);

    // Calls into each overlay from resident code
    RBHit;
    If rbHits <> 101 Then Error(4);
    If RAAdd(3) <> 8 Then Error(5);

    // OvlRA calls OvlRB, then runs its own code again
    If RATriple(4) <> 13 Then Error(6);

    // A String result from an overlay, made after a switch
    s := RAName2;
    If CompareStr(s, 'alpha-b') <> 0 Then Error(7);

    // OvlRA calls resident OvlRR, which calls OvlRB, then returns into
    // OvlRA, which must be back in the window
    If RAChain <> 202 Then Error(8);

    // A routine in OvlRA that calls OvlRB, then itself, ten deep
    If RADeep(10) <> 30 Then Error(9);

    // Calls that switch overlays every time
    For i := 1 To 50 Do
    Begin
        RBHit;
        n := RAAdd(i);
    End;
    If rbHits <> 152 Then Error(10);
    If n <> 55 Then Error(11);

    // A unit variable the program writes
    raCount := 40;
    If RAAdd(2) <> 42 Then Error(12);

    // Functions that call themselves: the program's, at levels 1 and 2,
    // and a resident unit's
    If Fact(7) <> 5040 Then Error(13);
    If Outer(4) <> 20 Then Error(14);
    If RRSum(10) <> 55 Then Error(15);

    If anyErrors Then ReportFailure;
End.
