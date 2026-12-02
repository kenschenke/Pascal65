# DhcpPoll

Moves DHCP on and returns its state.

## Declaration

    Uses Net;

    Function DhcpPoll : Byte;

## Description

*DhcpPoll* is a part of the net library. You must reference the net
library in a *Uses* statement.

After *DhcpStart*, call this function in a loop. Each call reads what
the network has sent, sends DHCP's next request when it is time, and
returns how far DHCP has got:

|Constant        |Value|Meaning                                   |
|----------------|-----|------------------------------------------|
|DhcpOff         |0    |DHCP hasn't started                       |
|DhcpDiscoverSent|1    |Looking for a DHCP server                 |
|DhcpOfferSeen   |2    |A server has offered an address           |
|DhcpRequestSent |3    |Asked the server for the address          |
|DhcpBound       |4    |The address is the MEGA65's               |
|DhcpFailed      |127  |DHCP gave up                              |

The `eth.bin` on the Pascal65 disk never gives up, so it never returns
*DhcpFailed*. A program should stop waiting after a time (see "Time
limits" in the [introduction](intro.md)).

It reads the network as *NetPoll* does, so a loop that waits for DHCP
doesn't need to call *NetPoll* too.

## Example

```
Program example;

Uses Net;

Var
    st, last : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        DhcpStart;
        last := 255;
        Repeat
            st := DhcpPoll;
            If st <> last Then Begin
                Writeln('DHCP state ', st);
                last := st;
            End;
        Until (st = DhcpBound) Or (GetKeyNoWait <> Chr(0));
    End;
End.
```
