# NetPoll

Reads and sends, and returns what happened.

## Declaration

    Uses Net;

    Function NetPoll : Byte;

## Description

*NetPoll* is a part of the net library. You must reference the net
library in a *Uses* statement.

Mega-IP does its work only when the program calls it. Each call to this
function reads what has arrived from the network, sends the bytes
queued by *TcpSend* and *TcpSendByte*, sends again what wasn't received,
moves a name lookup on, renews the DHCP address when it is time and
answers other computers' pings.

Call it often: every time round a program's main loop while connected,
and in a loop that waits for a lookup or a connection to close. Mega-IP
times what it waits for in frames, and it only counts a frame while it
is polled. A program that polls less often than once a frame makes those
waits longer.

It returns 0 while the connection is open and nothing has happened. When
something happens it returns these bits, once:

|Constant        |Value|Meaning                                        |
|----------------|-----|-----------------------------------------------|
|NetClosed       |1    |The other computer reset the connection        |
|NetPeerClosed   |2    |The other computer closed the connection       |
|NetLocalClosed  |4    |A close started by *TcpClose* has finished     |
|NetTimeWaitDone |8    |The closed connection's last wait has ended    |
|NetConnectFailed|16   |A connection failed                            |
|NetTxTimeout    |32   |Bytes sent weren't received, and the connection was dropped|

With no connection and nothing new to report, it returns 1.

When the other computer closes the connection, bytes it sent before may
still be waiting. Read them with *TcpRecv* before closing.

## Example

```
Program example;

Uses Net;

Var
    ev, ch : Byte;
    r : Integer;
    open : Boolean;

Begin
    If NetLoad Then Begin
        NetReset;
        // ...connect, then:
        open := True;
        While open Do Begin
            ev := NetPoll;
            If ev <> 0 Then open := False;
            Repeat
                r := TcpRecv;
                If r >= 0 Then Begin
                    ch := Byte(r);
                    Write(Chr(ch));
                End;
            Until r < 0;
        End;
        If (ev & NetPeerClosed) <> 0 Then Writeln('Closed by the host');
        TcpForceClose;
    End;
End.
```
