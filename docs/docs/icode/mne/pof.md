# POF Instruction

## Synopsis

```
POF <isFunction> <isLibrary>
```

## Description

The **POF** instruction pops the stack frame for a routine.

When a call's [JSR](../jsr) is followed only by its return label and the
parameters' [POP](../pop)s, code generation folds them and **POF** into
the call: the routine's return pops the parameters and the frame, and
nothing follows the call. A [DEL](../del) between them (a String value
parameter's copy, which the caller frees) keeps the call and **POF**
apart.

## IsFunction Operand

This is non-zero if the routine is a function (returns a value).

## IsLibrary Operand

This is non-zero if the routine is in a library. This is important
because library routines are called with a 6502 JSR instruction.
Declared routines in the Pascal code are called with a JMP instruction.
