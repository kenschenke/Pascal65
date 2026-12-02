# NetAbiVersion

Returns Mega-IP's version.

## Declaration

    Uses Net;

    Function NetAbiVersion : Word;

## Description

*NetAbiVersion* is a part of the net library. You must reference the net
library in a *Uses* statement.

This function returns the version of the routines `eth.bin` gives the
library: the major version in the high byte and the minor version in the
low byte. The `eth.bin` on the Pascal65 disk is version 1.0, so it
returns 256. It returns 0 before *NetLoad* has loaded `eth.bin`.

A program can check the major version to be sure it has an `eth.bin` the
library works with.

## Example

```
Program example;

Uses Net;

Var
    v : Word;

Begin
    If NetLoad Then Begin
        v := NetAbiVersion;
        Writeln('Mega-IP ', v Div 256, '.', v Mod 256);
    End;
End.
```
