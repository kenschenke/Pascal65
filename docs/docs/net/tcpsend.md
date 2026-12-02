# TcpSend

Queues a string's characters to send.

## Declaration

    Uses Net;

    Function TcpSend(s : String) : Byte;

## Description

*TcpSend* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function puts the string's characters in the 2K send queue, as
*TcpSendByte* does with each one, and returns how many it queued. It
stops at the first one that won't go: if no connection is open it
returns 0, and if the queue fills it returns fewer than the string's
length. The next *NetPoll* sends them.

The characters are sent as they are, in PETSCII. To send text to a
computer that expects ASCII, convert the letters first (see the
[introduction](intro.md)).

## Parameters

### s

The string to send. Its length byte isn't sent.

## Example

```
Program example;

Uses Net;

Var
    s : String;
    n, ev, ch : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        // ...connect, then:
        s := 'hello';
        n := TcpSend(s);
        // If the queue filled, let some go and send the rest
        While n < Length(s) Do Begin
            ev := NetPoll;
            ch := Byte(Ord(s[n + 1]));
            If TcpSendByte(ch) Then n := n + 1;
        End;
    End;
End.
```
