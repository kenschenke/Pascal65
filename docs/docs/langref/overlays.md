# Overlays

A compiled program shares memory from $2001 up to $C000 with its heap,
its runtime stack and, unless it uses `$StaticRuntime`, the runtime
library. A large program can run out of room for all of its code at once.
Overlays let it grow past that.

An overlay is a [unit](units.md) whose code isn't kept in memory all the
time. The program keeps one area of memory, the *overlay window*, for
overlay code. When the program calls a routine in an overlay unit, that
unit's code is copied into the window first, replacing the overlay that
was there. Only one overlay unit is in the window at a time, so the
window needs only to be as large as the largest one.

The overlays wait in a cache in the MEGA65's bank 5 ($52000-$5FFFF),
memory a compiled program doesn't otherwise use. Copying an overlay from
there into the window is a DMA copy that takes well under a millisecond,
so calling between overlays is cheap.

## Making a Unit an Overlay

A unit becomes an overlay with the `$Overlay` directive in its own
source, before or after **Interface**:

```
Unit Scores;

(* $Overlay *)

Interface

Procedure ShowScores;

Implementation

Procedure ShowScores;
Begin
    Writeln('High scores');
End;

End.
```

Nothing else changes. A program that uses the unit calls its routines and
uses its variables as it would any unit's:

```
Program Game;

Uses Scores;

Begin
    ShowScores;
End.
```

Each overlay unit is one overlay. The program itself, units without
`$Overlay` and libraries always stay in memory. `$Overlay` can't be used
in a program or a library.

Making a unit an overlay changes its interface, so the units and programs
that use it are compiled again the next time they are built (see
[Compiled Units](units.md#compiled-units)).

## What Works Across Overlays

* **Variables.** Every variable, an overlay unit's included, lives on the
  runtime stack, not in the code. The program and every unit can read and
  write an overlay unit's variables whichever overlay is in the window.
* **Calls in any direction.** Resident code can call an overlay, an
  overlay can call resident code or another overlay, and the calls can
  nest and recurse. When a call returns, the overlay that made it is put
  back in the window.
* **Routine pointers.** `@` can name a routine in an overlay unit. The
  pointer can be stored, passed and called like any routine pointer, and
  calling it switches to the routine's overlay. Two `@` of the same
  routine give the same pointer.
* **Strings and literals.** An overlay's string literals are in its own
  code, and a function's String result can be returned from one overlay
  and used in another.

## Restrictions

* **No interrupt callbacks in an overlay.** A routine that runs in an
  interrupt can't be in an overlay unit: it would replace the overlay
  under the code it interrupted. That rules out the procedures given to
  [SetRasterCallback](../funcref/setrastercallback.md), the Sprites
  library's collision callback and the Sound library's done callback.
  Declare them in the program or in a unit without `$Overlay`. If one is
  in an overlay, the program stops with the runtime error
  `overlay unimplemented runtime feature` the first time it is called.
* **At most 40 overlay routines' addresses.** The overlay manager keeps
  room for the routine pointers of 40 different overlay routines. Taking
  the address of a 41st stops the program with
  `overlay out of memory`. Taking the address of the same routine again
  doesn't count.
* **At most 64 calls into overlays at once.** Each call into an overlay
  that hasn't returned yet takes an entry on the overlay manager's return
  stack. Recursion that goes from one overlay unit to another more than 64
  deep stops the program with `overlay stack overflow`. A routine calling
  itself, or another routine in its own unit, uses no entries.
* **56K of overlays.** All of a program's overlays together must fit the
  56K cache. If they don't, the compiler reports
  **Overlay cache overflow**.
* **The program still has to fit.** The window takes the size of the
  largest overlay unit after the program's resident code, and the heap
  starts after it. If the program with its window doesn't fit, the
  compiler reports **Code segment overflow** (or **Too big; try static**
  for a program using the dynamic runtime), as for any program too large.
  Splitting a large overlay unit into two smaller ones shrinks the window.

## The Overlay File

A program with overlay units is two files: the program and its overlays.
The compiler writes the overlays to the program's name with `.ovl` added,
or in place of `.prg`. A program compiled from `game.pas` is `game`, and
its overlays are `game.ovl`.

The program reads its `.ovl` file from the disk it was loaded from the
first time it calls into an overlay. If the file is missing, or its length
isn't the one the compiler wrote, it stops with
`overlay file i/o failed` and returns to BASIC. To give the program to
someone else, give them the `.ovl` file with it (and `runtime4`, unless
it uses `$StaticRuntime`).

When the IDE runs a program, its overlay file is `zzprg.ovl` on the work
disk, beside `zzprg.prg`.

## Performance

Calling a routine in the overlay that is already in the window costs a
little more than an ordinary call. Calling one in another overlay adds
the copy into the window, and its return adds another copy back. Each
copy is fast, but a loop in resident code that calls two overlay units
in turn copies on every call. Keep routines that call each other often in
the same unit, or keep them resident.

## Memory Used by Overlays

The cache uses bank 5 from $52000 to $5FFFF. The Net library's Mega-IP
stack uses $50000-$515FF, below it, so a program can use both. A program
with overlay units also has the overlay manager, about 830 bytes of code,
and about 470 bytes of its variables after the resident code.
