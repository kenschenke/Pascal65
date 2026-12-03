// An overlay unit for ovlirq.pas: a raster callback can't be in one.

Unit OvlIQ;

(* $Overlay *)

Interface

Var
    iqTicks : Integer;

Procedure IQTick;

Implementation

Procedure IQTick;
Begin
    iqTicks := iqTicks + 1;
End;

End.
