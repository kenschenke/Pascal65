// A resident unit for ovlcall.pas. Its call to the overlay unit OvlB
// goes through the overlay manager.

Unit OvlR;

Interface

Procedure RunR;

Implementation

Uses OvlB;

Procedure RunR;
Begin
    BHit;
End;

End.
