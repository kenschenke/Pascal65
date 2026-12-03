Program OvlCross;

// Calls across overlays and back (plans/overlays.md Phase 5). Overlay
// OvlXA calls overlay OvlXB, which calls the resident OvlXR, which calls
// OvlXA again through a routine pointer to CallA. Each return must put
// the caller's overlay back: OvlXB's code after OvlXR returns, then
// OvlXA's after OvlXB returns.

Uses OvlXA, OvlXB, OvlXR;

Var
    anyErrors : Boolean;
    errList : String;
    i, n : Integer;

Procedure Error(num : Integer);
Begin
    Writeln('OvlCross (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

// Resident, so a routine pointer may name it. It calls OvlXA, whichever
// overlay is in the window.
Function CallA(n : Integer) : Integer;
Begin
    CallA := XAAgain(n) + XAId;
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
    If Length(acc) < 150 Then acc := acc + 'ovlcross:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    anyErrors := false;
    errList := '';

    Writeln('Running overlay cross tests');

    xrCall := @CallA;
    xrRuns := 0;

    // Resident to OvlXA through the pointer, no overlay in the window
    If XRRun(3) <> 1007 Then Error(1);
    If xrRuns <> 1 Then Error(2);

    // OvlXA -> OvlXB -> OvlXR -> CallA -> OvlXA, and back:
    // XAAgain(6) = 12, CallA 13, XRRun 1013, XBRun 1113, XAStart 1123
    xaMark := 0;
    xbMark := 0;
    If XAStart(5) <> 1123 Then Error(3);
    If xrRuns <> 2 Then Error(4);
    // Each ran its own code after its callee returned
    If xbMark <> 202 Then Error(5);
    If xaMark <> 101 Then Error(6);

    // From the program into OvlXB, which calls OvlXA through OvlXR
    xbMark := 0;
    If XBRun(1) <> 1105 Then Error(7);
    If xbMark <> 202 Then Error(8);

    // Again and again: XAStart(i) is 2 * i + 1113
    For i := 1 To 20 Do n := XAStart(i);
    If n <> 1153 Then Error(9);
    If xrRuns <> 23 Then Error(10);
    If XAId + XBId <> 3 Then Error(11);

    If anyErrors Then ReportFailure;
End.
