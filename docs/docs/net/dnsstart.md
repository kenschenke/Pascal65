# DnsStart

Starts looking up a host name.

## Declaration

    Uses Net;

    Function DnsStart(host : String) : Boolean;

## Description

*DnsStart* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function starts asking the DNS server (see *SetDNS*) for the
address of a host name, such as `example.com`, and returns at once. It
returns False if the name is empty, too long or not a valid host name,
and True if the lookup started.

Then call *NetPoll* and *DnsState* in a loop until the state is *DnsDone*
or *DnsFail*. *NetPoll* sends the question, reads the answer and asks
again if no answer comes, up to eight times. When the state is
*DnsDone*, *DnsResult* returns the address.

## Parameters

### host

The host name, up to 127 characters. Each part between the dots can be
up to 63. Upper and lower case are the same.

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
        DhcpStart;
        Repeat
            st := DhcpPoll;
        Until (st = DhcpBound) Or (GetKeyNoWait <> Chr(0));
        If DnsStart('example.com') Then Begin
            Repeat
                ev := NetPoll;
                st := DnsState;
            Until (st = DnsDone) Or (st = DnsFail);
            If st = DnsDone Then Begin
                ip := DnsResult;
                Writeln(ip Mod 256, '.', ip Div 256 Mod 256, '.',
                    ip Div 65536 Mod 256, '.', ip Div 65536 Div 256);
            End Else
                Writeln('Not found');
        End;
    End;
End.
```
