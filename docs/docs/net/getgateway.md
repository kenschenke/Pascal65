# GetGateway

Returns the gateway's address.

## Declaration

    Uses Net;

    Function GetGateway : Cardinal;

## Description

*GetGateway* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns the gateway's address, as *SetGateway* or DHCP set
it. The address *a.b.c.d* has *a* in the low byte and *d* in the high
byte. It returns 0 before *NetLoad* has loaded `eth.bin`.

## Example

```
Program example;

Uses Net;

Var
    gw : Cardinal;

Begin
    If NetLoad Then Begin
        gw := GetGateway;
        Writeln(gw Mod 256, '.', gw Div 256 Mod 256, '.',
            gw Div 65536 Mod 256, '.', gw Div 65536 Div 256);
    End;
End.
```
