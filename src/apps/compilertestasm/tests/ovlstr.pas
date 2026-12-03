Program OvlStr;

// String literals and String results across overlay switches
// (plans/overlays.md Phase 5). A literal is in its module's code, so an
// overlay's literals are in the window only while it is. A function's
// String result is a string object, freed by whatever uses it, after
// the switch back. The loop at the end runs out of memory if a switch
// leaks one, as strleak.pas's do.

Uses OvlSA, OvlSB;

Const
    Loops = 2000;

Var
    anyErrors : Boolean;
    errList : String;
    i : Integer;
    s, t : String;

Procedure Error(num : Integer);
Begin
    Writeln('OvlStr (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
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
    If Length(acc) < 150 Then acc := acc + 'ovlstr:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    anyErrors := false;
    errList := '';

    Writeln('Running overlay string tests');

    // Each overlay's own literals
    s := SALit;
    If s <> 'from sa' Then Error(1);
    s := SBLit;
    If s <> 'from sb' Then Error(2);
    If saName <> 'sa name' Then Error(3);

    // OvlSA's literal, passed to OvlSB
    s := SAEcho;
    If s <> 'literal in sa' Then Error(4);
    If SALen <> 12 Then Error(5);
    SAKeep;
    s := SALit;
    If sbLast <> 'kept by sa' Then Error(6);

    // The program's literal through both
    s := SAWrap('prog');
    If s <> '[prog]!' Then Error(7);
    If SBEcho('prog lit') <> 'prog lit' Then Error(8);

    // Results of both overlays joined in one
    s := SAMix;
    If s <> 'from safrom sbfrom sa' Then Error(9);

    // Results used in expressions, not assigned
    If Length(SAWrap('x')) <> 4 Then Error(10);
    If SAWrap(SBLit) <> '[from sb]!' Then Error(11);
    If SALit + SBLit <> 'from safrom sb' Then Error(12);
    If SAUp(SBEcho(saName)) <> 'SA NAME' Then Error(13);
    t := WriteStr(SALit, '/', SBLit);
    If t <> 'from sa/from sb' Then Error(14);

    // A leak in any of these runs out of memory
    For i := 1 To Loops Do
    Begin
        s := SAWrap(SBLit);
        t := SAMix;
        If SBEcho(s) <> s Then Error(15);
        If Length(SAEcho + t) <> 34 Then Error(16);
    End;
    If s <> '[from sb]!' Then Error(17);

    If anyErrors Then ReportFailure;
End.
