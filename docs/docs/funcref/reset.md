# Reset

Open a file for reading

## Declaration

    Procedure Reset(Var f : File);

## Description

*Reset* opens a file of type **File** or **Text** for reading.

The file must have the type its name was assigned with (see
[Assign](../assign)): SEQ unless the name ends in `,p` or `,u`. Opening
a PRG file without `,p`, for example, is a file type mismatch.

## Errors

If an error occurs, *IOResult* returns an error code. IOResult can be
one of the following:

|Number|Description        |
|------|-------------------|
|0     |No error           |
|2     |File not found     |
|102   |File not assigned  |
|106   |File currently open|
|108   |File type mismatch |
|152   |Drive not ready    |

## Example ##

```
Program example;

Var
    fh : File Of Integer;
    i : Integer;

Begin
    Assign(fh, 'numbers');
    Reset(fh);
    Read(fh, i);
    Close(fh);
End.
```
