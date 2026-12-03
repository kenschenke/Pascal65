Program FileTest;

Type
    FileRec = Record
        n : Integer;
        f : Text;
    End;
    FileArrRec = Record
        n : Integer;
        files : Array[1..2] Of Text;
    End;

Var
	anyErrors : Boolean;
    errList : String;

Procedure Error(num : Integer);
Begin
    Writeln('FileTest (', num, ')');
    anyErrors := true;
    If Length(errList) < 60 Then errList := errList + WriteStr(' ', num);
End;

Procedure TestNotAssigned;
Var f : Text;
Begin
    Rewrite(f);
    If IOResult <> 102 Then Error(105);
    Reset(f);
    If IOResult <> 102 Then Error(106);
End;

Procedure TestNotFound;
Var f : Text;
Begin
    Assign(f, 'missing');
    Reset(f);
    If IOResult <> 2 Then Error(100);
End;

Procedure TestNotOpen;
Var
    ft : Text;
    fi : File Of Integer;
    i : Integer;
    s : String;
Begin
    Assign(ft, 'fnotest');
    Assign(fi, 'fnoint');

    Writeln(ft, 'Test');
    If IOResult <> 103 Then Error(107);
    Write(fi, 12345);
    If IOResult <> 103 Then Error(108);

    Readln(ft, s);
    If IOResult <> 103 Then Error(109);
    Read(fi, i);
    If IOResult <> 104 Then Error(110);

    Close(ft);
    If IOResult <> 103 Then Error(111);
End;

Procedure TestNotOpenForReading;
Var
    ft : Text;
    fi : File Of Integer;
    i : Integer;
    s : String;
Begin
    Assign(ft, 'fnortest');
    Rewrite(ft);
    Assign(fi, 'fnorint');
    Rewrite(fi);

    Readln(ft, s);
    If IOResult <> 104 Then Error(112);
    Read(fi, i);
    If IOResult <> 104 Then Error(113);

    Close(ft);
    Close(fi);
End;

Procedure TestNotOpenForWriting;
Var
    ft : Text;
    fi : File Of Integer;
Begin
    Assign(ft, 'fnowtest');
    Rewrite(ft);
    Assign(fi, 'fnowint');
    Rewrite(fi);

    Close(ft);
    Close(fi);
    Reset(ft);
    Reset(fi);

    Writeln(ft, 'Test Output');
    If IOResult <> 105 Then Error(114);
    Write(fi, 12345);
    If IOResult <> 105 Then Error(115);

    Close(ft);
    Close(fi);
End;

Procedure TestInvalidFilename;
Var f : Text;
Begin
    Assign(f, 'filenameistoolong');
    If IOResult <> 7 Then Error(101);
    Assign(f, 'file*name');
    If IOResult <> 7 Then Error(102);
    Assign(f, 'file?name');
    If IOResult <> 7 Then Error(103);
    Assign(f, 'validfn');
    If IOResult <> 0 Then Error(104);
    Assign(f, 'file,name');
    If IOResult <> 7 Then Error(122);
    Assign(f, 'fifteencharname');
    If IOResult <> 0 Then Error(123);
    Assign(f, 'sixteencharnames');
    If IOResult <> 0 Then Error(124);
    // File type suffixes: only ",s", ",p" or ",u" at the very end
    Assign(f, 'foo,x');
    If IOResult <> 7 Then Error(125);
    Assign(f, 'foo,s,w');
    If IOResult <> 7 Then Error(126);
    Assign(f, 'a,b,p');
    If IOResult <> 7 Then Error(127);
    Assign(f, ',p');
    If IOResult <> 7 Then Error(128);
    Assign(f, 'foo,');
    If IOResult <> 7 Then Error(129);
    Assign(f, 'seventeencharsxxx,p');
    If IOResult <> 7 Then Error(130);
    Assign(f, 'foo,p');
    If IOResult <> 0 Then Error(131);
End;

Procedure TestTooManyOpen;
Var
    files : Array[1..10] Of Text;
    i : ShortInt;
Begin
    For i := 1 To 10 Do Assign(files[i], WriteStr('file', i));

    For i := 1 To 9 Do Begin
        Rewrite(files[i]);
        If IOResult <> 0 Then Error(30);
    End;
    Rewrite(files[10]);
    If IOResult <> 4 Then Error(31);

    For i := 1 To 9 Do Close(files[i]);
End;

Procedure TestFileCurrentlyOpen;
Var f : Text;
Begin
    Assign(f, 'openfile');
    Rewrite(f);
    Rename(f, 'newopen');
    If IOResult <> 106 Then Error(40);
    Erase(f);
    If IOResult <> 106 Then Error(41);
    Rewrite(f);
    If IOResult <> 106 Then Error(42);
    Reset(f);
    If IOResult <> 106 Then Error(43);
    Close(f);
End;

// Files in arrays and records are freed with them (issue 17): each one's
// name is freed and, if it is open, it is closed.

// Assigns files in an array and a record without opening any. A name
// that isn't freed with them runs the heap out of memory in the loop.
Procedure AssignOnly;
Var
    a : Array[1..8] Of Text;
    r : FileRec;
    i : ShortInt;
Begin
    For i := 1 To 8 Do Assign(a[i], 'sixteencharname1');
    Assign(r.f, 'sixteencharname2');
End;

// Each of these leaves a file open, written to but not closed.
Procedure OpenInRecord(name : String);
Var r : FileRec;
Begin
    Assign(r.f, name);
    Rewrite(r.f);
    Writeln(r.f, name);
End;

Procedure OpenInArray(name : String);
Var a : Array[1..3] Of Text;
Begin
    Assign(a[1], 'neveropened');
    Assign(a[2], name);
    Rewrite(a[2]);
    Writeln(a[2], name);
End;

Procedure OpenInArrayOfRecords(name : String);
Var a : Array[1..2] Of FileRec;
Begin
    Assign(a[2].f, name);
    Rewrite(a[2].f);
    Writeln(a[2].f, name);
End;

Procedure OpenInRecordArray(name : String);
Var r : FileArrRec;
Begin
    Assign(r.files[2], name);
    Rewrite(r.files[2]);
    Writeln(r.files[2], name);
End;

// The file must have been closed when it was freed, so its line was
// written, and freeing it must not have set IOResult.
Procedure CheckClosed(name : String; num : Integer);
Var
    f : Text;
    s : String;
Begin
    If IOResult <> 0 Then Error(num);
    s := '';
    Assign(f, name);
    Reset(f);
    If IOResult <> 0 Then Error(num + 1);
    Readln(f, s);
    If s <> name Then Error(num + 2);
    Close(f);
    Erase(f);
    If IOResult <> 0 Then Error(num + 3);
End;

Procedure TestFreeFileHandles;
Var
    i, bad : Integer;
Begin
    bad := 0;
    For i := 1 To 1000 Do Begin
        AssignOnly;
        If IOResult <> 0 Then Inc(bad);
    End;
    If bad <> 0 Then Error(140);

    OpenInRecord('frrec');
    CheckClosed('frrec', 141);
    OpenInArray('frarr');
    CheckClosed('frarr', 145);
    OpenInArrayOfRecords('frarrrec');
    CheckClosed('frarrrec', 149);
    OpenInRecordArray('frrecarr');
    CheckClosed('frrecarr', 153);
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
    If Length(acc) < 150 Then acc := acc + 'filetestb:' + errList + '; ';
    Assign(f, 'testfailed');
    Rewrite(f);
    Writeln(f, acc);
    Close(f);
End;

Begin
	anyErrors := false;
	errList := '';

	Writeln('Running file test B');

    TestNotFound;
    TestInvalidFilename;
    TestNotAssigned;
    TestNotOpen;
    TestNotOpenForReading;
    TestNotOpenForWriting;
    TestFileCurrentlyOpen;
    TestTooManyOpen;
    TestFreeFileHandles;

    If anyErrors Then ReportFailure;
End.
