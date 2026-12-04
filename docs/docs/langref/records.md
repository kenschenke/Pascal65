# Records

Pascal records are a data type that contains one or more values.  They are like structs in C or classes without methods.

## Syntax

Records are defined in the **Type** section of a program like this:

```
Type
    <Record-Type-Name> = Record
        <Field-1> : <Type-1>;
        <Field-2> : <Type-2>;
        <Field-n> : <Type-n>;
    End;
```

## Anonymous Records

Variables can be declared to be of an anonymous record type, like this:

```
Var
    Student : Record
        Age : Integer;
        Grade : ShortInt;
    End;
```

The disadvantage is that the Student variable cannot be passed to a function or procedure because it is not a named type.

## Nested Records

Record definitions can be nested, even anonymously.

```
Type
    OuterRecord = Record
        Field1 : Integer;
        Field2 : Integer;
        InnerRecord : Record
            InnerField1 : Integer;
            InnerField2 : Integer;
        End;
    End;
```

## Accessing Record Fields

Record fields are accessed using the dot operator, like this:

```
Type
    Student = Record
        Age : Integer;
        Grade : ShortInt;
    End;

Var
    s : Student;

Begin
    s.age := 12;
    s.grade := 6;

    Writeln('Student is in grade ', s.grade);
End;
```

## Assigning Records

A record can be assigned to another record of the same type as a whole.

```
Type
    Student = Record
        Name : String;
        Age : Integer;
    End;

Var
    a, b : Student;

Begin
    b.Name := 'Alice';
    b.Age := 12;
    a := b;
    b.Name := 'Bob';    // a.Name is still 'Alice'
End.
```

The assignment copies the record. Every field is copied, including the
strings, arrays and records the fields hold, so changing one record
afterwards doesn't change the other. The strings and arrays the target held
before the assignment are discarded. Assigning a record to itself (`a := a`)
does nothing.

A field of a record, an element of an array, or a **Var** parameter can be
on either side. A common use is swapping two elements in a sort:

```
temp := list[i];
list[i] := list[j];
list[j] := temp;
```

Both sides must be the same record type. Two records declared separately,
even with the same fields, are different types; declare a named type and use
it for both. A record that contains a file, directly or in a field that is a
record or array, can't be assigned, because the copy would share the open
file.

A record reached through a pointer can't be assigned to another record
reached through a pointer (`p↑ := q↑`). One side must be a variable or a
parameter, or a field or element of one. See [Pointers](../pointers).

A function can't return a record. Use a **Var** parameter instead.

## Record Storage

This section describes how Pascal65 stores records in computer memory.  It is not
necessary to know this information to write Pascal programs.  This is here
primarily for developers writing libraries and for those curious.

Record fields are stored directly in a block of memory with no padding or
packing.  For example, a record defined as follows:

```
Record
    month, day, year : Integer;
End;
```

and declared as:

```
    date.month := 10;
    date.day := 15;
    date.year := 1970;
```

would be stored in memory as:

```
$0a $00 $0f $00 $b2 $07
```

If a record contains an array the array is stored directly within the record's
memory. If a record contains a string, the string pointer is stored in the record.
