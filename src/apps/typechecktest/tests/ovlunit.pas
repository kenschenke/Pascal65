// Unit for Error Test 25. It's an overlay, so the address of its own
// routines can't be taken either.

Unit OvlUnit;

(* $Overlay *)

Interface

Var OvlVar : Integer;

Procedure OvlProc(num : Integer);
Function OvlFunc(num : Integer) : Integer;

Implementation

Type
    ProcType = Procedure(num : Integer);

Var p : ProcType;

Procedure Private(num : Integer); Begin End;

Procedure OvlProc(num : Integer);
Begin
    p := @Private;      (* $ExpectError 86 *)
    p := @OvlProc;      (* $ExpectError 86 *)
End;

Function OvlFunc(num : Integer) : Integer;
Begin
    OvlFunc := num;
End;

End.
