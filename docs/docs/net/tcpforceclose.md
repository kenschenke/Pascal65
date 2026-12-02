# TcpForceClose

Drops the connection at once.

## Declaration

    Uses Net;

    Procedure TcpForceClose;

## Description

*TcpForceClose* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure forgets the connection without telling the other
computer. Bytes waiting to be sent or read are thrown away, and a
connection being made, a name lookup and listening for a connection all
stop. The addresses and ports are kept.

Call it before a program ends, or after *NetPoll* reports that the other
computer has closed or reset the connection, so a new connection can be
made. After *TcpClose*, call it if the close takes too long.

## Example

```
Program example;

Uses Net;

Var
    ev : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        // ...connect, then:
        Repeat
            ev := NetPoll;
        Until (ev <> 0) Or (GetKeyNoWait <> Chr(0));
        TcpForceClose;
    End;
End.
```
