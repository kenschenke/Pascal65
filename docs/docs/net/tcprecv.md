# TcpRecv

Reads a received byte.

## Declaration

    Uses Net;

    Function TcpRecv : Integer;

## Description

*TcpRecv* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns the next byte from the 4K receive buffer, 0 to
255, or -1 if no byte is waiting. It doesn't read the network: bytes
arrive in the buffer when the program calls *NetPoll* or
*TcpConnectPoll*. Read every waiting byte after each *NetPoll*, so the
buffer doesn't fill.

If *SetAsciiMode* has turned ASCII mode on, the byte has been converted
from ASCII to PETSCII.

Bytes the other computer sent before closing the connection can still be
read once *NetPoll* reports the close. A new connection throws away any
left unread.

## Example

```
Program example;

Uses Net;

Var
    r : Integer;
    ev, ch : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        SetAsciiMode(True);
        // ...connect, then:
        Repeat
            ev := NetPoll;
            Repeat
                r := TcpRecv;
                If r >= 0 Then Begin
                    ch := Byte(r);
                    Write(Chr(ch));
                End;
            Until r < 0;
        Until ev <> 0;
    End;
End.
```
