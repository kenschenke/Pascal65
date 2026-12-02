# GetRemoteIP

Returns the address of the other computer.

## Declaration

    Uses Net;

    Function GetRemoteIP : Cardinal;

## Description

*GetRemoteIP* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns the address of the other computer: the one
*SetRemoteIP* set or, once *TcpAcceptPoll* has accepted a connection,
the one that connected. The address *a.b.c.d* has *a* in the low byte and
*d* in the high byte. It returns 0 before *NetLoad* has loaded
`eth.bin`.

## Example

```
Program example;

Uses Net;

Var
    ip : Cardinal;
    ev : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        TcpListen(23);
        Repeat
            ev := NetPoll;
        Until TcpAcceptPoll <> 0;
        If TcpAcceptPoll = 1 Then Begin
            ip := GetRemoteIP;
            Writeln('Connection from ', ip Mod 256, '.',
                ip Div 256 Mod 256, '.', ip Div 65536 Mod 256, '.',
                ip Div 65536 Div 256);
        End;
        TcpForceClose;
    End;
End.
```
