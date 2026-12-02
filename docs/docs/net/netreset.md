# NetReset

Resets the Ethernet controller.

## Declaration

    Uses Net;

    Procedure NetReset;

## Description

*NetReset* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure resets the MEGA65's Ethernet controller and Mega-IP. Call
it once after *NetLoad*, before using the network.

It takes about four seconds, with interrupts off the whole time, so the
raster interrupt's work, such as the Sound library's, stops until it
returns.

It forgets any connection, DHCP, name lookup and listening, and throws
away the bytes waiting to be sent or read. It keeps the addresses and
ports, so they can be set before it or after it.

## Example

```
Program example;

Uses Net;

Begin
    If NetLoad Then Begin
        Writeln('Resetting the Ethernet controller');
        NetReset;
        Writeln('Done');
    End;
End.
```
