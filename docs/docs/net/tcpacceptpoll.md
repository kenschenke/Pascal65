# TcpAcceptPoll

Checks for a connection from another computer.

## Declaration

    Uses Net;

    Function TcpAcceptPoll : Byte;

## Description

*TcpAcceptPoll* is a part of the net library. You must reference the net
library in a *Uses* statement.

After *TcpListen*, call this function in a loop. Each call reads the
network as *NetPoll* does, and returns:

|Value|Meaning                                              |
|-----|-----------------------------------------------------|
|0    |Still waiting                                        |
|1    |A computer has connected                             |
|2    |Listening failed (a connection was already open)     |

Once a computer connects, the connection is used like one made with
*TcpConnect*, and listening stops. *GetRemoteIP* gives the address of
the computer that connected.

## Example

```
Program example;

Uses Net;

Var
    st : Byte;
    ip : Cardinal;

Begin
    If NetLoad Then Begin
        NetReset;
        TcpListen(2323);
        Repeat
            st := TcpAcceptPoll;
        Until st <> 0;
        If st = 1 Then Begin
            ip := GetRemoteIP;
            Writeln('Connection from ', ip Mod 256, '.',
                ip Div 256 Mod 256, '.', ip Div 65536 Mod 256, '.',
                ip Div 65536 Div 256);
            st := TcpSend('hello');
        End;
    End;
End.
```
