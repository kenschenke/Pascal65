# TcpSendByte

Queues a byte to send.

## Declaration

    Uses Net;

    Function TcpSendByte(b : Byte) : Boolean;

## Description

*TcpSendByte* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function puts a byte in the 2K send queue and returns True. The
next *NetPoll* sends the bytes queued by then, so bytes queued one at a
time go out together. It returns False if no connection is open or the
queue is full. When the queue is full, call *NetPoll* until the other
computer has taken some of it, then try again.

The byte is sent as it is. To send text to a computer that expects
ASCII, convert the letters first (see the [introduction](intro.md)).

## Parameters

### b

The byte to send.

## Example

```
Program example;

Uses Net;

Var
    ok : Boolean;

Begin
    If NetLoad Then Begin
        NetReset;
        // ...connect, then send a carriage return and line feed:
        ok := TcpSendByte(13);
        ok := TcpSendByte(10);
        If Not ok Then Writeln('Not sent');
    End;
End.
```
