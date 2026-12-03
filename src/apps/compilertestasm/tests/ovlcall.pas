// Calls into overlay units (plans/overlays.md Phase 2). Its objTests
// don't link it: the Makefile dumps its object file and the units' and
// compares them with objdumps/ (objdumps.py). Its linkTests entry links
// it (Phase 3), and the Makefile checks the PRG and ovlcall.ovl against
// the object files (ovllayout.py). It isn't run. The startup calls each
// overlay unit's init block through the overlay manager, and the
// resident unit's with a JSR. The program's calls into OvlA and OvlB go
// through the overlay manager, and its calls to OvlR and to its own
// routine are plain calls.

Program OvlCall;

Uses OvlA, OvlB, OvlR;

Var
    total : Integer;

Procedure Local;
Begin
    RunR;
End;

Begin
    RunA;
    total := SumA(2);
    Local;
    BHit;
    Writeln(total, ' ', aRuns, ' ', bHits);
End.
