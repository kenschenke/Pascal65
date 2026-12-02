# TcpListenStop

Stops waiting for a connection.

## Declaration

    Uses Net;

    Procedure TcpListenStop;

## Description

*TcpListenStop* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure stops listening for the connection *TcpListen* waits
for. A connection already accepted stays open.

## Example

```
Program example;

Uses Net;

Var
    st : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        TcpListen(2323);
        Writeln('Press a key to stop waiting');
        Repeat
            st := TcpAcceptPoll;
            If GetKeyNoWait <> Chr(0) Then Begin
                TcpListenStop;
                st := 2;
            End;
        Until st <> 0;
    End;
End.
```
