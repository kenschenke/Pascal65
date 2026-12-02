# GetSubnetMask

Returns the subnet mask.

## Declaration

    Uses Net;

    Function GetSubnetMask : Cardinal;

## Description

*GetSubnetMask* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns the subnet mask, as *SetSubnetMask* or DHCP set it.
The mask *a.b.c.d* has *a* in the low byte and *d* in the high byte. It
returns 0 before *NetLoad* has loaded `eth.bin`.

## Example

```
Program example;

Uses Net;

Var
    m : Cardinal;

Begin
    If NetLoad Then Begin
        m := GetSubnetMask;
        Writeln(m Mod 256, '.', m Div 256 Mod 256, '.',
            m Div 65536 Mod 256, '.', m Div 65536 Div 256);
    End;
End.
```
