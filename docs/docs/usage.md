# Usage

**Pascal65** is both an integrated development environment as well as a compiler. If desired,
the compiler can be used independently of the IDE.

## Starting the IDE

The IDE can be started by running:

```
DLOAD"*"
RUN
```

or

```
DLOAD"PASCAL65"
RUN
```

The compiler can be run inside the IDE and this is the normal workflow during development.

When the IDE starts, it looks for a work disk, a disk of your own for your files, apart
from the Pascal65 disk. It may show the work disk dialog first. See
[Work Disks](workdisks.md).

## Screen modes

The editor has three screen modes, which the same Escape keys as BASIC's screen editor
choose: **Esc 4** for 40 columns by 25 rows, **Esc 5** for 80 by 50 and **Esc 8** for
80 by 25, the mode the IDE starts in. A line longer than the screen scrolls sideways.
At 40 columns the status bar, the key help and the build line are shorter, the
directory screen shows one column of files, and Left and Right move a page. The theme
screen (**F4**) is always 80 by 25. The mode lasts until you change it: the editor
comes back in it after a compile, the theme screen, the work disk dialog and a program
run with **F5**, which starts in the mode the editor was in.

## Compiling in the IDE

**F7** compiles the current file and **F5** compiles and runs it. Both save every open
file first. After a compile, the IDE goes straight back to the editor. If the compile
found an error, **F5** doesn't run the program.

Before the file, the IDE compiles each unit it uses whose compiled unit file (.tpu) is
missing or out of date (see [Compiled Units](langref/units.md#compiled-units)).
**F8** (Rebuild All) compiles every unit it uses first, current or not, then the
file. The current file can be a unit: it is compiled to its .tpu file, and **F5**
doesn't run anything.

The line above the key help at the bottom of the screen shows the result of the last
compile:

```
Build Success: Errors: 0, Warnings: 3
Build Failed: Errors: 2, Warnings: 0
```

**F11** steps to the next error or warning and **F9** to the previous one. The line then
shows the message, its line and its file, and which entry it is. A message too long
for the line is cut before "Showing":

```
Error Incompatible assignment, line 16, hello.pas                   Showing 1 of 3
```

At 40 columns the entry is shorter: E or W, then the line, the message and the file,
which is left out when it's the file you're editing:

```
E 16: Incompatible assignment Msg 1 of 3
```

The editor switches to the file, opening it if it isn't open, puts the cursor on the
line and highlights the line in the theme's error or warning color (see **F4**, Syntax
Highlighting Colors). Stepping past the last entry goes back to the first. An error in a
file that isn't on the disk, such as a library unit, is shown but the editor doesn't move.

The IDE keeps the first 32 errors and warnings; the totals count all of them. The line
numbers are from the compile, so editing the file above an error doesn't move its line.
After **F5** runs the program, the IDE starts fresh and the warnings are gone. Use
**F7** to see them again.

## Running the Compiler

The compiler can be run independently of the IDE if desired, like this:

```
DLOAD"COMPILER"
RUN
```

When run like this, the compiler will prompt for a source filename.  A filename can be provided
on the command line like this:

```
DLOAD"COMPILER"
RUN
```

The compiler works on its own disk unless the filename starts with a device number and
a colon, such as **9:src.pas**, which uses the work disk on unit 9 (see
[Work Disks](workdisks.md#the-command-line-compiler)).
