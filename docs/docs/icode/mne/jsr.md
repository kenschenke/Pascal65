# JSR Instruction

## Synopsis

```
JSR <routineLabel> <routineLevel> <callKind>
```

## Description

The **JSR** instruction calls a routine. The stack frame and parameters
must already have been set up prior to this instruction.

## RoutineLabel Operand

This is the label of the routine to call.

## RoutineLevel Operand

The scope level of the routine.

## CallKind Operand

The kind of routine it calls:

|Value|Routine                                                          |
|-----|-----------------------------------------------------------------|
|0    |A routine of the module, or of a unit that isn't an overlay      |
|1    |A library's routine                                              |
|2    |An overlay unit's routine, called from outside the unit          |

This is important because library routines are called with a 6502 JSR
instruction. Declared routines in the Pascal code are called with a JMP
instruction. A call into an overlay unit from another module goes
through the runtime's overlay manager, which loads the unit's overlay
first (see [OIC](../oic)). A call inside the overlay unit is kind 0.
