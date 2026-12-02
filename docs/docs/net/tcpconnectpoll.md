# TcpConnectPoll

Moves a connection on and returns its state.

## Declaration

    Uses Net;

    Function TcpConnectPoll : Byte;

## Description

*TcpConnectPoll* is a part of the net library. You must reference the
net library in a *Uses* statement.

After *TcpConnect*, call this function in a loop. Each call reads what
the network has sent, sends the next step of the connection when it is
time, and returns these bits:

|Constant      |Value|Meaning                                   |
|--------------|-----|------------------------------------------|
|ConnConnected |1    |The connection is open                    |
|ConnFailed    |2    |The connection failed                     |
|ConnInProgress|4    |Still connecting                          |
|ConnArpWait   |8    |Finding the other computer on the network |
|ConnSynSent   |16   |The request to connect has gone out       |

Stop when the result has *ConnConnected* or *ConnFailed* in it. Once it
returns one of those, the attempt is over. Mega-IP returns *ConnFailed*
when the other computer refuses the connection, or doesn't answer after
a few tries. To give up sooner, call *TcpConnectCancel*.

Outside an attempt it returns *ConnConnected* while a connection is open,
and 0 otherwise.

It reads the network as *NetPoll* does, so a loop that waits for a
connection doesn't need to call *NetPoll* too.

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
        Writeln('Press a key to give up');
        Repeat
            st := TcpConnectPoll;
            If GetKeyNoWait <> Chr(0) Then Begin
                TcpConnectCancel;
                st := ConnFailed;
            End;
        Until (st & (ConnConnected + ConnFailed)) <> 0;
        If (st & ConnConnected) <> 0 Then Writeln('Connected');
    End;
End.
```
