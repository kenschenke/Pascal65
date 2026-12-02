# SetGateway

Sets the gateway's address.

## Declaration

    Uses Net;

    Procedure SetGateway(a, b, c, d : Byte);

## Description

*SetGateway* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure sets the address of the gateway, *a.b.c.d*: the router
that connects the network to others, such as the Internet. A computer
outside the MEGA65's network, as the subnet mask decides, is reached
through it. On a home network it is usually the router's address. The
default is 192.168.1.1.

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
        SetLocalIP(10, 0, 0, 20);
        SetSubnetMask(255, 255, 255, 0);
        SetGateway(10, 0, 0, 1);
    End;
End.
```
