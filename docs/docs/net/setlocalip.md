# SetLocalIP

Sets the MEGA65's address.

## Declaration

    Uses Net;

    Procedure SetLocalIP(a, b, c, d : Byte);

## Description

*SetLocalIP* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure sets the MEGA65's own IP address, *a.b.c.d*. Use it on a
network without DHCP, or to choose the address yourself. Pick an address
no other computer on the network uses. The default is 192.168.1.75.

*DhcpStart* sets it to 0.0.0.0, and DHCP sets it once bound.

## Parameters

### a, b, c, d

The four numbers of the address, *a* first.

## Example

```
Program example;

Uses Net;

Begin
    If NetLoad Then Begin
        NetReset;
        SetLocalIP(192, 168, 1, 76);
        SetSubnetMask(255, 255, 255, 0);
        SetGateway(192, 168, 1, 1);
        SetDNS(192, 168, 1, 1);
    End;
End.
```
