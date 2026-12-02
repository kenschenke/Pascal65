# NetLoad

Loads eth.bin, Mega-IP's code.

## Declaration

    Uses Net;

    Function NetLoad : Boolean;

## Description

*NetLoad* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function reads `eth.bin` into bank 4. It reads it from the disk the
program was loaded from, or from unit 8 if it isn't there. It returns
True if the file was loaded and False if it wasn't found or isn't
Mega-IP's code.

Call it before any other routine in the library. Until it succeeds, the
other routines do nothing: a function returns 0, False, or -1 for
*TcpRecv*. After it, call *NetReset* once before using the network.

Each call loads `eth.bin` again, which forgets any connection and puts
every address and port back to its default (see the
[introduction](intro.md)).

## Example

```
Program example;

Uses Net;

Begin
    If NetLoad Then Begin
        NetReset;
        Writeln('Ready');
    End Else
        Writeln('eth.bin not found');
End.
```
