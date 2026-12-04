# DCA Instruction

## Synopsis

```
DCA <label> <kind>
```

## Description

The **DCA** instruction assigns a whole record or array to another, using a
declaration block in the data segment. It is a deep copy: the strings,
records and arrays the source holds are copied, and the ones the target held
are freed first. If the target and the source are the same, nothing is done.

The source is pushed first and the target second, so the target is at the
top of the stack. Both are removed from the stack.

For a record or a static array, both are the addresses of the data. The
target keeps its memory and the source is copied into it.

For a dynamic array, the source is the array's address and the target is the
address of the variable that holds the target array. The target's array is
freed, the source is copied to a new array and its address is stored in the
variable.

## Label Operand

This is a label linking to the declaration block of the record or array in
the data segment.

## Kind

|Number|Description  |
|------|-------------|
|2     |Record       |
|5     |Static array |
|133   |Dynamic array|

## See Also

[DCF](../dcf)
