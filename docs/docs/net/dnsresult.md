# DnsResult

Returns the address a lookup found.

## Declaration

    Uses Net;

    Function DnsResult : Cardinal;

## Description

*DnsResult* is a part of the net library. You must reference the net
library in a *Uses* statement.

Once *DnsState* returns *DnsDone*, this function returns the address the
DNS server gave for the name. The address *a.b.c.d* has *a* in the low
byte and *d* in the high byte. Before then its value means nothing.

To connect to the address, pass its four numbers to *SetRemoteIP*.

## Example

```
Program example;

Uses Net;

Var
    st, ev : Byte;
    ip : Cardinal;

Begin
    If NetLoad Then Begin
        NetReset;
        // ...get an address, then:
        If DnsStart('example.com') Then Begin
            Repeat
                ev := NetPoll;
                st := DnsState;
            Until st <> DnsWait;
            If st = DnsDone Then Begin
                ip := DnsResult;
                SetRemoteIP(Byte(ip Mod 256), Byte(ip Div 256 Mod 256),
                    Byte(ip Div 65536 Mod 256), Byte(ip Div 65536 Div 256));
            End;
        End;
    End;
End.
```
