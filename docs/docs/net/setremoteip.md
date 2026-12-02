# SetRemoteIP

Sets the address to connect to.

## Declaration

    Uses Net;

    Procedure SetRemoteIP(a, b, c, d : Byte);

## Description

*SetRemoteIP* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure sets the address of the computer *TcpConnect* connects
to, *a.b.c.d*. To connect by host name, look the name up first with
*DnsStart* and pass the address *DnsResult* returns. The default is
192.168.1.1.

## Parameters

### a, b, c, d

The four numbers of the address, *a* first.

## Example

```
Program example;

Uses Net;

Var
    st : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        SetRemoteIP(192, 168, 1, 10);
        SetRemotePort(23);
        st := TcpConnect;
    End;
End.
```
