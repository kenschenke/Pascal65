# SetAsciiMode

Turns received ASCII into PETSCII, or not.

## Declaration

    Uses Net;

    Procedure SetAsciiMode(on : Boolean);

## Description

*SetAsciiMode* is a part of the net library. You must reference the net
library in a *Uses* statement.

Most computers on a network send text in ASCII, whose letters are at
different codes from PETSCII's. With *on* True, *TcpRecv* turns the
ASCII letters it receives into PETSCII, so a program can print them.
With False, the default, it returns the bytes as they arrived: use that
for binary data, or for a host that sends PETSCII.

It doesn't change what *TcpSend* and *TcpSendByte* send. The
[introduction](intro.md) has a procedure that sends a string as ASCII.

## Parameters

### on

True to turn received ASCII letters into PETSCII, False to leave the
bytes as they are.

## Example

```
Program example;

Uses Net;

Var
    r : Integer;
    ch : Byte;

Begin
    If NetLoad Then Begin
        NetReset;
        SetAsciiMode(True);
        // ...connect, then:
        r := TcpRecv;
        If r >= 0 Then Begin
            ch := Byte(r);
            Write(Chr(ch));
        End;
    End;
End.
```
