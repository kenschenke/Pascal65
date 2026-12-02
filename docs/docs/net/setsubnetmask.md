# SetSubnetMask

Sets the subnet mask.

## Declaration

    Uses Net;

    Procedure SetSubnetMask(a, b, c, d : Byte);

## Description

*SetSubnetMask* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure sets the subnet mask, *a.b.c.d*, which says which
addresses are on the MEGA65's own network. Mega-IP reaches those
directly and every other address through the gateway. Most home networks
use 255.255.255.0, the default: every address whose first three numbers
match the MEGA65's is on its network.

*DhcpStart* sets it to 0.0.0.0, and DHCP sets it once bound.

## Parameters

### a, b, c, d

The four numbers of the mask, *a* first.

## Example

```
Program example;

Uses Net;

Begin
    If NetLoad Then Begin
        NetReset;
        SetLocalIP(172, 16, 4, 9);
        SetSubnetMask(255, 255, 0, 0);
        SetGateway(172, 16, 0, 1);
    End;
End.
```
