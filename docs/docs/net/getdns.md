# GetDNS

Returns the DNS server's address.

## Declaration

    Uses Net;

    Function GetDNS : Cardinal;

## Description

*GetDNS* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns the DNS server's address, as *SetDNS* or DHCP set
it. The address *a.b.c.d* has *a* in the low byte and *d* in the high
byte. It returns 0 before *NetLoad* has loaded `eth.bin`.

## Example

```
Program example;

Uses Net;

Var
    ip : Cardinal;

Begin
    If NetLoad Then Begin
        ip := GetDNS;
        Writeln(ip Mod 256, '.', ip Div 256 Mod 256, '.',
            ip Div 65536 Mod 256, '.', ip Div 65536 Div 256);
    End;
End.
```
