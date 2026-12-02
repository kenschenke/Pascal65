# TcpTxIdle

Returns True when everything sent has been received.

## Declaration

    Uses Net;

    Function TcpTxIdle : Boolean;

## Description

*TcpTxIdle* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns True when the send queue is empty and the other
computer has acknowledged every byte sent. Until then, call *NetPoll*:
it sends the queue and sends again what wasn't received.

Use it to wait before closing a connection, or before queueing more
than the 2K send queue holds.

## Example

```
Program example;

Uses Net;

Var
    n, ev : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        // ...connect, then:
        n := TcpSend('hello');
        Repeat
            ev := NetPoll;
        Until TcpTxIdle Or (ev <> 0);
        TcpClose;
    End;
End.
```
