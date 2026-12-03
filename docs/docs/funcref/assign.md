# Assign

Set the filename for a file

## Declaration

    Procedure Assign(Var f : File; filename : String);

## Description

*Assign* sets the filename for a file of type **File** or **Text**.

A filename has 1 to 16 characters. It can't contain `*`, `?` or a comma,
except for a file type at the end:

|Ending  |File type          |
|--------|-------------------|
|(none)  |SEQ                |
|`,s`    |SEQ                |
|`,p`    |PRG                |
|`,u`    |USR                |

The letter can be either case. The file type isn't part of the name, so
`'sprites,p'` names the file **sprites** and still allows 16 characters
before the comma. See [File Types](../../langref/files#file-types).

## Errors

If an error occurs, *IOResult* returns an error code. IOResult can be
one of the following:

|Number|Description     |
|------|----------------|
|0     |No error        |
|7     |Invalid filename|

A name that is too long or empty, contains `*`, `?` or a comma, or ends
in a comma and a letter other than s, p or u is an invalid filename.

## Example ##

```
Program example;

Var
    fh : File Of Integer;
    ft : Text;
    fp : File Of Byte;

Begin
    Assign(fh, 'numbers');
    Assign(ft, 'words.txt');
    Assign(fp, 'sprites,p');  // A PRG file named "sprites"
End.
```
