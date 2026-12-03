// Error Test 25 - The address of a routine in an overlay unit
//
// @ of an overlay unit's routine is a thunk the overlay manager makes
// (plans/overlays.md Phase 6), so it checks without an error, here and
// in ovlunit.pas, which is an overlay and takes the address of its own
// routines. It was errOverlayRoutineAddress.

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
    p := @OvlProc;
    f := @OvlFunc;
    p := @Local;
    q := @OvlVar;
    OvlProc(1);
    OvlVar := OvlFunc(2);
End.
