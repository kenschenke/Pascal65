Program OvlIrq;

// Ends with a runtime error from the overlay manager. ovltest.sh runs it.
// @IQTick is a thunk into the overlay OvlIQ, and the raster callback runs
// it in an interrupt, where it can't switch overlays: the manager must
// print "overlay" and "unimplemented runtime feature", and the program
// must return to BASIC. It isn't part of the chain.

Uses OvlIQ;

Var
    i, n : Integer;

Begin
    Writeln('ovlirq started');
    SetRasterCallback(@IQTick);
    n := 0;
    For i := 1 To 30000 Do n := n + 1;
    Writeln('ovlirq should not get here');
End.
