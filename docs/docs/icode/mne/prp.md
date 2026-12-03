# PRP Instruction

## Synopsis

```
PRP <routineLabel> <routineLevel> <callKind>
```

## Description

The **PRP** instruction pushes a routine pointer to the stack.

## RoutineLabel Operand

This is the label of the routine to reference.

## RoutineLevel Operand

The scope level of the routine.

## CallKind Operand

The kind of routine, as [JSR](../jsr)'s third operand gives it:

|Value|Routine                                                          |
|-----|-----------------------------------------------------------------|
|0    |A routine of the module, or of a unit that isn't an overlay      |
|2    |An overlay unit's routine, wherever its address is taken         |

An overlay routine's address is a thunk that the overlay manager makes
when the program runs: code generation puts the overlay's number in the
pointer's fourth byte and calls the manager in place of pushing the
pointer, and the manager pushes the thunk's address with the fourth byte
0. Calling the thunk loads the routine's overlay, calls the routine and
puts the caller's overlay back.
