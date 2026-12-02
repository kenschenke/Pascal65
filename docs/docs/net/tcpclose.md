# TcpClose

Closes the connection.

## Declaration

    Uses Net;

    Procedure TcpClose;

## Description

*TcpClose* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure starts closing the connection the polite way: the bytes
already queued are still sent, then the other computer is told the
connection is done. It does nothing unless a connection is open, either
fully or after the other computer has closed its side.

Keep calling *NetPoll* after it. *TcpTxIdle* returns True once every
byte sent has been received, and *NetPoll* returns *NetLocalClosed* when
the close has finished. To drop the connection at once instead, call
*TcpForceClose*.

## Example

```
Program example;

Uses Net;

Var
    n, ev : Byte;
    tries : Word;

Begin
    If NetLoad Then Begin
        NetReset;
        // ...connect, then:
        n := TcpSend('bye');
        TcpClose;
        tries := 0;
        Repeat
            ev := NetPoll;
            tries := tries + 1;
        Until ((ev & NetLocalClosed) <> 0) Or (tries = 50000);
        TcpForceClose;
    End;
End.
```
