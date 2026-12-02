// Error Test 25 - The address of a routine in an overlay unit
//
// A routine pointer called later, or a library callback, could find
// another overlay in memory, so @ of an overlay unit's routine is an
// error (plans/overlays.md). ovlunit.pas is an overlay and takes the
// address of its own routines. @ of an overlay unit's variable, and of
// a routine elsewhere, is fine.

Program OverlayAddresses;

Uses OvlUnit;

Type
    ProcType = Procedure(num : Integer);
    FuncType = Function(num : Integer) : Integer;

Var
    p : ProcType;
    f : FuncType;
    q : ^Integer;

Procedure Local(num : Integer); Begin End;

Begin
    p := @OvlProc;      (* $ExpectError 86 *)
    f := @OvlFunc;      (* $ExpectError 86 *)
    p := @Local;
    q := @OvlVar;
    OvlProc(1);
    OvlVar := OvlFunc(2);
End.
