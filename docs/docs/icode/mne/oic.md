# OIC Instruction

## Synopsis

```
OIC <label>
```

## Description

The **OIC** instruction calls an overlay unit's init block. It does what
[UIC](../uic) does for any other unit, but through the runtime's overlay
manager: an overlay unit's code, its init block included, isn't in memory
until the manager loads the unit's overlay.

The program's startup calls each unit's init block in the order of the
units, with **OIC** for an overlay unit (declared with `(* $Overlay *)`)
and [UIC](../uic) for the others.

### Label Operand

The operand is the label of the unit's init block, its entry 0: the
unit's name followed by `.0` (see [entries](../../intro#entries)).
