Program OvlFail;

// Ends with a runtime error from the overlay manager. ovltest.sh runs it
// without its overlay file and with a short or long one (the manager
// prints "overlay" and "file i/o failed"), then with the right one:
// EvSum(120) recurses across OvlEv and OvlOd past the manager's return
// stack of 64 entries ("overlay" and "stack overflow"). Either way it
// must return to BASIC. It isn't part of the chain.

Uses OvlEv, OvlOd, OvlRc;

Var
    n : Integer;

Function ProgEven(n : Integer) : Boolean;
Begin
    ProgEven := IsEven(n);
End;

Function ProgSum(n : Integer) : Integer;
Begin
    ProgSum := EvSum(n);
End;

Begin
    Writeln('ovlfail started');
    rcEven := @ProgEven;
    rcSum := @ProgSum;
    n := EvSum(120);
    Writeln('ovlfail should not get here');
End.
