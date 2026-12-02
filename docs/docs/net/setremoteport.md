# SetRemotePort

Sets the port to connect to.

## Declaration

    Uses Net;

    Procedure SetRemotePort(port : Word);

## Description

*SetRemotePort* is a part of the net library. You must reference the net
library in a *Uses* statement.

This procedure sets the port *TcpConnect* connects to on the other
computer. The port picks the service: 23 is telnet and 80 is a web
server. The default is 23.

## Parameters

### port

The port, 1 to 65535.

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
        SetRemotePort(80);
        st := TcpConnect;
    End;
End.
```
