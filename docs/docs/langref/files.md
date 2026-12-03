# Files

The Pascal language can read write and write to two different kinds of files: data files
and text files. Data files contain one type of Pascal data type, designated when the file
variable is declared.

A Pascal program can have up to nine files opened at a time. The Commodore Kernal limits the
number of open files to ten. Pascal reserves one of those ten for a command and error
channel to the drive.

## Data Files

Data files are declared with the **File** data type like this:

    Var fh : File Of Integer;

In this case, the file contains integers. A data file can contain any declared data type
except strings, but including records and arrays. For strings, use a text file instead.

### Creating and Writing a Data File

To create a data file and write to it, first declare the file variable. Then assign a filename
and open it for writing. Then write data to the file and finally close it. Following is an
example:

```
Program FileDemo;

Var fh : File Of Integer;

Begin
    Assign(fh, 'numbers');  // The filename is "numbers"
    Rewrite(fh);   // Open the file for writing
    Write(fh, 12345);
    Write(fh, -1001);
    Write(fh, 101, 102, -529);
    Close(fh);
End.
```

### Reading a Data File

Reading a data file is very similar to writing it. The program assigns the filename,
opens it, reads from it, and closes it.

```
Program FileDemo;

Var fh : File Of Integer;
    i : Integer;

Begin
    Assign(fh, 'numbers');  // The filename is "numbers"
    Reset(fh);  // Open the file for reading
    While Not Eof(fh) Do Begin
        Read(fh, i);
        Writeln('i is ', i);
    End;
    Close(fh);
End.
```

## Text Files

Text files contain plain text, separated by carriage returns. Programs read from and
write to text files in a similar way as reading from and writing to the console. The
process for opening and closing text files is a lot like data files.

### Creating and Writing a Text File

To create a text file and write to it, first declare the file variable. Then assign a filename
and open it for writing. Then write data to the file and finally close it. Following is an
example:

```
Program FileDemo;

Var fh : Text;

Begin
    Assign(fh, 'textfile.txt');  // The filename is "textfile.txt"
    Rewrite(fh);   // Open the file for writing
    Writeln(fh, 'This is the first line');
    Writeln(fh, 12345:10, -23456);  // Integers are written as strings
    Close(fh);
End.
```

### Reading a Text File

Reading a text file is very similar to writing it. The program assigns the filename,
opens it, reads from it, and closes it.

```
Program FileDemo;

Var fh : File Of Integer;
    i, j : Integer;
    s : String;

Begin
    Assign(fh, 'textfile.txt');  // The filename is "textfile.txt"
    Reset(fh);  // Open the file for reading
    Readln(fh, s);  // Read the entire first line into "s"
    Readln(fh, i, j); // Read numbers from the second line into "i" and "j"
    Close(fh);
End.
```

## File Types

Commodore disks have several file types. Pascal reads and writes three:
SEQ, PRG and USR. A file is SEQ unless its name ends in a file type when
it is assigned:

```
Assign(f, 'scores');     // SEQ
Assign(f, 'scores,s');   // SEQ
Assign(f, 'level1,p');   // PRG
Assign(f, 'notes,u');    // USR
```

The ending isn't part of the name: the second line assigns the same file
as the first. A name still has up to 16 characters before the ending.

*Rewrite* creates the file with that type, replacing any file of the
same name whatever its type. *Reset* opens it only if it has that type;
otherwise *IOResult* is 108 (file type mismatch).

### PRG Files

The first two bytes of a PRG file are the address the KERNAL's LOAD puts
it at, low byte first. Pascal doesn't treat them specially: reading a
PRG file reads them as data, and a program that writes a PRG file to be
loaded writes them itself. For example, this writes a file that loads at
$C000:

```
Program WritePrg;

Var f : File Of Byte;
    b : Byte;

Begin
    Assign(f, 'data,p');
    Rewrite(f);
    b := $00;
    Write(f, b);    // The load address, $C000: low byte
    b := $C0;
    Write(f, b);    // then high byte
    For b := 1 To 3 Do Write(f, b);    // The data
    Close(f);
End.
```

## File Routines

Here is a complete list of the file routines in the Pascal runtime.

|Name                              |Description                                       |
|----------------------------------|--------------------------------------------------|
|[Assign](../../funcref/assign)    |Set the filename for a file handle                |
|[Close](../../funcref/close)      |Close an open file                                |
|[EOF](../../funcref/eof)          |Checks if a file has reached end-of-file condition|
|[Erase](../../funcref/erase)      |Delete a file                                     |
|[IOResult](../../funcref/ioresult)|Gets the error number for the last file operation |
|[Rename](../../funcref/rename)    |Rename a file                                     |
|[Reset](../../funcref/reset)      |Open a file for reading                           |
|[Rewrite](../../funcref/rewrite)  |Open a file for writing                           |
