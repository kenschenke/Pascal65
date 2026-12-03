Program OvlPtr;

// Routine pointers to overlay routines (plans/overlays.md Phase 6). @ of
// one is a thunk the overlay manager makes, which switches to the
// routine's overlay and back. The pointers are called from the program,
// from the resident OvlPT and from the overlay OvlPB, and are taken in
// the program, in an overlay of another's routine and in an overlay of
// its own routines (an interface one and a private one). Each overlay
// runs its own code after a call returns, so the wrong overlay in the
// window would fail. The manager has 40 thunks, and the loop takes @ 120
// times, so taking @ of a routine again must give the thunk it has.

Uses OvlPT, OvlPA, OvlPB;

Var
    anyErrors : Boolean;
    errList : String;
    f, g : PFunc;
    i, n : Integer;

Procedure Error(num : Integer);
Begin
    Writeln('OvlPtr (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

Procedure ReportFailure;
Var
    t : Text;
    acc : String;
Begin
    // Keep entries from earlier tests
    acc := '';
    Assign(t, 'testfailed');
    Reset(t);
    If IOResult = 0 Then Readln(t, acc);
    Close(t);
    If Length(acc) < 150 Then acc := acc + 'ovlptr:' + errList + '; ';
    Assign(t, 'testfailed');
    Rewrite(t);
    Writeln(t, acc);
    Close(t);
End;

// Takes @ in a routine, at level 2, and calls the pointer
Function ViaLocal(n : Integer) : Integer;
Var
    h : PFunc;
Begin
    h := @PBTimes;
    ViaLocal := h(n) + 1;
End;

Begin
    anyErrors := false;
    errList := '';

    Writeln('Running overlay pointer tests');

    // The program calls a pointer, no overlay in the window
    f := @PAPlus;
    If f(1) <> 1002 Then Error(1);

    // A resident unit calls a pointer the program took
    If PTCall(@PBTimes, 4) <> 8 Then Error(2);

    // A private routine's pointer, taken in its own overlay
    PASetPriv;
    If paPriv(5) <> 15 Then Error(3);

    // An overlay takes @ of another's routine, OvlPT calls it, and the
    // first overlay runs on: 6 + 1
    If PAOther(3) <> 7 Then Error(4);

    // An overlay calls pointers into another overlay and into itself,
    // and runs on (+ 5)
    If PBCallPtr(@PAPlus, 2) <> 1008 Then Error(5);
    If PBCallPtr(paPriv, 1) <> 8 Then Error(6);
    If PBCallPtr(@PBTimes, 4) <> 13 Then Error(7);

    // An overlay takes @ of its own interface routine
    PBSetSelf;
    If pbSelf(7) <> 14 Then Error(8);
    If ViaLocal(10) <> 21 Then Error(9);

    // The same routines again and again: one thunk each
    n := 0;
    For i := 1 To 60 Do
    Begin
        f := @PAPlus;
        g := @PBTimes;
        n := f(i) + g(i);
    End;
    If n <> 1181 Then Error(10);
    For i := 1 To 20 Do n := PAOther(i);
    If n <> 41 Then Error(11);

    If anyErrors Then ReportFailure;
End.
