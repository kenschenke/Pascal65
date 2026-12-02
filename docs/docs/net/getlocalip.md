# GetLocalIP

Returns the MEGA65's address.

## Declaration

    Uses Net;

    Function GetLocalIP : Cardinal;

## Description

*GetLocalIP* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns the MEGA65's own IP address, as *SetLocalIP* or
DHCP set it. The address *a.b.c.d* has *a* in the low byte and *d* in
the high byte. It returns 0 before *NetLoad* has loaded `eth.bin`.

## Example

```
Program example;

Uses Net;

Procedure ShowIP(ip : Cardinal);
Begin
    Write(ip Mod 256, '.');
    ip := ip Div 256;
    Write(ip Mod 256, '.');
    ip := ip Div 256;
    Write(ip Mod 256, '.');
    Writeln(ip Div 256);
End;

Begin
    If NetLoad Then ShowIP(GetLocalIP);     // 192.168.1.75
End.
```
