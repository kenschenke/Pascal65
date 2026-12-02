# DnsState

Returns the lookup's state.

## Declaration

    Uses Net;

    Function DnsState : Byte;

## Description

*DnsState* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns how far the lookup *DnsStart* started has got:

|Constant|Value|Meaning                                            |
|--------|-----|---------------------------------------------------|
|DnsIdle |0    |No lookup has started                              |
|DnsWait |1    |Waiting for the DNS server's answer                |
|DnsDone |2    |Found: *DnsResult* returns the address              |
|DnsFail |3    |The name doesn't exist or the server didn't answer |

It doesn't read the network itself, so a loop that waits for a lookup
must call *NetPoll* too. *NetReset* and *TcpForceClose* set it back to
*DnsIdle*.

## Example

```
Program example;

Uses Net;

Var
    st, ev : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        // ...get an address, then:
        If DnsStart('example.com') Then
            Repeat
                ev := NetPoll;
                st := DnsState;
            Until st <> DnsWait;
    End;
End.
```
