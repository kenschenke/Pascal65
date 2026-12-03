Program TypeErr;

// The compiler must refuse this program: the type checker reports
// errIncompatibleAssignment. runCompiler checks the error after type
// checking and stops there, as the compiler does. compiletests.s compiles
// it on its own, expects exactly that error and doesn't run it. (It
// replaced ovladdr, whose @ of an overlay routine became a thunk.)

Var
    i : Integer;

Begin
    i := 'x';
End.
