(*
    Error Test 112 - expect errDirectiveUnitOnly on line 8
    Overlay directive in a library. The parser finds out it's a library
    at Implementation Library and reports the directive's line.
*)

Unit Test;
(* $Overlay *)

Interface

Procedure PublicProc;

Implementation Library

End.
