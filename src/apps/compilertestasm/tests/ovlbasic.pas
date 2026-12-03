Program OvlBasic;

// Resident code calling into overlay units (plans/overlays.md Phase 5).
// The overlay units' variables are on the runtime stack like any unit's,
// so the program reads and writes them whatever overlay is in the
// window, and an overlay routine writes the program's variables through
// a Var parameter.

Uses OvlBA, OvlBB;

Var
    anyErrors : Boolean;
    errList : String;
    g, i : Integer;
    gArr : Array[1..3] Of Integer = (10, 20, 30);
    s : String;

Procedure Error(num : Integer);
Begin
    Writeln('OvlBasic (', num, ')');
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
    If Length(acc) < 150 Then acc := acc + 'ovlbasic:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
    anyErrors := false;
    errList := '';

    Writeln('Running overlay basic tests');

    // The init blocks ran from their overlays
    If baCount <> 10 Then Error(1);
    If baName <> 'ba' Then Error(2);
    If baList[3] <> 3 Then Error(3);
    If bbVal <> 3 Then Error(4);
    If baTotal <> 0 Then Error(5);

    // An overlay routine writes its unit's variable
    BAInc;
    If baCount <> 11 Then Error(6);

    // The program writes it, with the other overlay in the window
    If BBDouble(4) <> 8 Then Error(7);
    baCount := 20;
    If BAGetCount <> 20 Then Error(8);

    // The unit's array, read by the overlay and written by the program
    If BASum <> 15 Then Error(9);
    If BBDouble(bbVal) <> 6 Then Error(10);
    baList[5] := 50;
    If BASum <> 60 Then Error(11);

    // The overlay writes the program's variables through Var parameters
    g := 5;
    BAAddTo(g, 7);
    If g <> 12 Then Error(12);
    BAAddTo(gArr[2], 3);
    If gArr[2] <> 23 Then Error(13);
    If (gArr[1] <> 10) Or (gArr[3] <> 30) Then Error(14);

    // The unit's record, set by the overlay and read by the program with
    // the other overlay in the window
    BASetPt(3, 4, 'pt');
    If BBDouble(1) <> 2 Then Error(15);
    If (baPt.x <> 3) Or (baPt.y <> 4) Then Error(16);
    If baPt.tag <> 'pt' Then Error(17);
    baPt.tag := baPt.tag + '2';
    If BBDouble(2) <> 4 Then Error(18);
    If baPt.tag <> 'pt2' Then Error(19);

    // Calls that switch overlays every time
    For i := 1 To 100 Do
    Begin
        BAStore(i);
        g := BBDouble(i);
    End;
    If baTotal <> 5050 Then Error(20);
    If g <> 200 Then Error(21);

    // An implementation variable, in a String result
    s := BAName2;
    If s <> 'ba77' Then Error(22);

    If anyErrors Then ReportFailure;
End.
