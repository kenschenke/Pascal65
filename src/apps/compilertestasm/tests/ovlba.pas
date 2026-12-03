// An overlay unit for ovlbasic.pas. Its variables, a record and an array
// among them, are set up by its init block, which runs from its overlay,
// and the program reads and writes them while OvlBB is in the window.

Unit OvlBA;

(* $Overlay *)

Interface

Type
    BAPoint = Record
        x, y : Integer;
        tag : String;
    End;

Var
    baCount : Integer = 10;
    baTotal : LongInt;
    baName : String = 'ba';
    baList : Array[1..5] Of Integer = (1, 2, 3, 4, 5);
    baPt : BAPoint;

Procedure BAInc;
Function BAGetCount : Integer;
Function BASum : Integer;
Procedure BASetPt(x, y : Integer; t : String);
Procedure BAAddTo(Var n : Integer; k : Integer);
Procedure BAStore(n : Integer);
Function BAName2 : String;

Implementation

Var
    baPriv : Integer = 77;

Procedure BAInc;
Begin
    baCount := baCount + 1;
End;

Function BAGetCount : Integer;
Begin
    BAGetCount := baCount;
End;

Function BASum : Integer;
Var
    i, t : Integer;
Begin
    t := 0;
    For i := 1 To 5 Do t := t + baList[i];
    BASum := t;
End;

Procedure BASetPt(x, y : Integer; t : String);
Begin
    baPt.x := x;
    baPt.y := y;
    baPt.tag := t;
End;

// Writes the caller's variable, a program global or an array element
Procedure BAAddTo(Var n : Integer; k : Integer);
Begin
    n := n + k;
End;

Procedure BAStore(n : Integer);
Begin
    baTotal := baTotal + n;
End;

// Reads an implementation variable
Function BAName2 : String;
Begin
    BAName2 := baName + WriteStr(baPriv);
End;

End.
