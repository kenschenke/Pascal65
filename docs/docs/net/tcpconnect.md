# TcpConnect

Starts a connection.

## Declaration

    Uses Net;

    Function TcpConnect : Byte;

## Description

*TcpConnect* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function starts a TCP connection to the address and port set with
*SetRemoteIP* and *SetRemotePort*, and returns at once. Then call
*TcpConnectPoll* until its result has *ConnConnected* or *ConnFailed* in
it.

It returns the same bits as *TcpConnectPoll* (see
[TcpConnectPoll](tcpconnectpoll.md)). If a connection is already open
it returns *ConnConnected*. If one is already being made it returns that
one's state and doesn't start another.

Each new connection uses the next local port (see *SetLocalPort*), and
throws away any bytes left unread from the last one.

## Example

```
Program example;

Uses Net;

Var
    st : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        SetRemoteIP(192, 168, 1, 10);
        SetRemotePort(23);
        st := TcpConnect;
        Repeat
            st := TcpConnectPoll;
        Until (st & (ConnConnected + ConnFailed)) <> 0;
        If (st & ConnConnected) <> 0 Then Begin
            Writeln('Connected');
            TcpForceClose;
        End Else
            Writeln('Connection failed');
    End;
End.
```
