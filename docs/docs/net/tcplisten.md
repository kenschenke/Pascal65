# TcpListen

Waits for another computer to connect.

## Declaration

    Uses Net;

    Procedure TcpListen(port : Word);

## Description

*TcpListen* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure makes the MEGA65 accept a connection on a port, and
returns at once. Then call *TcpAcceptPoll* until another computer
connects. The port becomes the local port (see *SetLocalPort*).

It only listens when no connection is open or being made; otherwise
*TcpAcceptPoll* reports that it failed. Mega-IP holds one connection, so
it stops listening once one is accepted. Call *TcpListen* again after
that connection closes to accept another. *TcpListenStop* stops
listening.

## Parameters

### port

The port number to accept connections on.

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
        Writeln('Waiting on port 2323');
        Repeat
            st := TcpAcceptPoll;
        Until st <> 0;
        If (st & 1) <> 0 Then Writeln('Connected');
    End;
End.
```
