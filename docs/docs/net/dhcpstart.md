# DhcpStart

Asks the network for an address.

## Declaration

    Uses Net;

    Procedure DhcpStart;

## Description

*DhcpStart* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure starts DHCP, which asks the network's DHCP server, usually
the router, for an address. It returns at once. Call *DhcpPoll* until it
returns *DhcpBound*: the local address, subnet mask and gateway are then
set, and the DNS server too if the network named one.

It sets the local address, subnet mask and gateway to 0.0.0.0 until
then. Calling it again starts over.

The `eth.bin` on the Pascal65 disk keeps asking until it gets an answer,
so DHCP never ends with *DhcpFailed*. A program should give up after a
time (see "Time limits" in the [introduction](intro.md)).

Once bound, the address is lent to the MEGA65 for a time. Mega-IP renews
it while the program calls *NetPoll*.

## Example

```
Program example;

Uses Net;

Var
    st : Byte;
    ip : Cardinal;

Begin
    If NetLoad Then Begin
        NetReset;
        DhcpStart;
        Writeln('Press a key to give up');
        Repeat
            st := DhcpPoll;
        Until (st = DhcpBound) Or (GetKeyNoWait <> Chr(0));
        If st = DhcpBound Then Begin
            ip := GetLocalIP;
            Writeln('Address ', ip Mod 256, '.', ip Div 256 Mod 256, '.',
                ip Div 65536 Mod 256, '.', ip Div 65536 Div 256);
        End;
    End;
End.
```
