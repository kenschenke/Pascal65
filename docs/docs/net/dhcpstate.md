# DhcpState

Returns DHCP's state.

## Declaration

    Uses Net;

    Function DhcpState : Byte;

## Description

*DhcpState* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns how far DHCP has got, as *DhcpPoll* does, but
without reading the network or moving DHCP on. The values are listed
under [DhcpPoll](dhcppoll.md). It returns *DhcpOff* before *DhcpStart*,
and after *NetReset*.

## Example

```
Program example;

Uses Net;

Begin
    If NetLoad Then Begin
        NetReset;
        If DhcpState <> DhcpBound Then
            Writeln('No address from DHCP yet');
    End;
End.
```
