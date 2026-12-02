# TcpConnectCancel

Gives up on a connection.

## Declaration

    Uses Net;

    Procedure TcpConnectCancel;

## Description

*TcpConnectCancel* is a part of the net library. You must reference the
net library in a *Uses* statement.

This procedure stops a connection *TcpConnect* started and hasn't
finished. If the request to connect has already gone out, it tells the
other computer the attempt is off. It does nothing if no connection is
being made.

Call it when a program stops waiting for *TcpConnectPoll*, such as after
its own time limit.

## Example

```
Program example;

Uses Net;

Var
    st : Byte;
    tries : Word;

Begin
    If NetLoad Then Begin
        NetReset;
        SetRemoteIP(192, 168, 1, 10);
        st := TcpConnect;
        tries := 0;
        Repeat
            st := TcpConnectPoll;
            tries := tries + 1;
        Until ((st & (ConnConnected + ConnFailed)) <> 0) Or (tries = 50000);
        If (st & ConnConnected) = 0 Then TcpConnectCancel;
    End;
End.
```
