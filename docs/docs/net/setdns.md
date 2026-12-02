# SetDNS

Sets the DNS server's address.

## Declaration

    Uses Net;

    Procedure SetDNS(a, b, c, d : Byte);

## Description

*SetDNS* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure sets the address of the DNS server, *a.b.c.d*, which
*DnsStart* asks to look up host names. The default is 8.8.8.8, a public
DNS server. DHCP sets it once bound, if the network names one, and
leaves it as it was if not.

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
        SetDNS(1, 1, 1, 1);
    End;
End.
```
