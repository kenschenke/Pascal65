# SetLocalPort

Sets the MEGA65's port for a connection.

## Declaration

    Uses Net;

    Procedure SetLocalPort(port : Word);

## Description

*SetLocalPort* is a part of the net library. You must reference the net
library in a *Uses* statement.

A connection has a port at each end. This procedure sets the MEGA65's.
Each time *TcpConnect* starts a new connection it adds 1 to the port and
uses that, so connections one after another use different ports. The
default is 49152, so the first connection uses 49153.

A program that connects to the same computer each time it runs can
start from a different port each time, so the other computer doesn't
take a new connection for an old one. The telnet example uses a number
from the MEGA65's random number generator:

    SetLocalPort(Word($C000) + Word(Peek($D7EF)));

*TcpListen* sets the local port to the port it listens on.

## Parameters

### port

The port, 1 to 65535. Use 49152 or above, the range kept for this.

## Example

```
Program example;

Uses Net;

Var
    st : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        SetLocalPort(Word($C000) + Word(Peek($D7EF)));
        SetRemoteIP(192, 168, 1, 10);
        st := TcpConnect;
    End;
End.
```
