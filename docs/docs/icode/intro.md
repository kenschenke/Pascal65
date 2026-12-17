# Intermediate Code

The Pascal65 compiler uses intermediate code during the code generation
phase of compilation. Intermediate code is a mid-level language that
bridges the gap between the syntax tree produced by the parser and the
low-level object code in the finished program. Intermediate code is
similar to assembly language.

It is not necessary to understand intermediate code to use the Pascal65
compiler. This is documented for those curious but mostly as a future
reference for compiler maintenance and language developers.

## Structure

The Pascal65 intermediate code consists of instructions followed by
operands. The type of instruction defines the number of expected operands.
The intermediate code instructions are designed to be executed by a stack-based
virtual machine or translated directly into object code.

The intermediate code is designed to be entirely self-contained. References within
the code are done using labels. For example, the instructions for a loop would
use a label to mark the start of the loop and a [BRA](../mne/bra) instruction
would reference that label to cause the code to execute at the start of the loop
for each iteration.

In addition to execution instructions, literal data can also be stored within the code.
A [DAT](../mne/dat) instruction defines a data segment containing literal data.
This might be a string literal or an array literal or a data block defining an array
or record schema. These blocks of data are referenced within the code using a label.

## File

An intermediate code file holds one module, a program or a unit. A compile
writes one for the program and one for each of its Pascal units, which
code generation reads in turn. A file starts with a header and the imports
and frames tables, which aren't instructions, followed by the
instructions. The last instruction is [EOM](../mne/eom). Words are low
byte first.

|Offset|Size|Contents                                               |
|------|----|-------------------------------------------------------|
|0     |2   |"IC" ($49, $43)                                        |
|2     |1   |The format's version, 7                                |
|3     |1   |The kind: 0 a program, 1 a unit, 2 an overlay unit     |
|4     |1   |The runtime mode: 0 dynamic, 1 static (a unit's is 0)   |
|5     |2   |The runtime stack size (a unit's is 0)                 |
|7     |2   |The module's own global (level 1) slots                |
|9     |1   |The length of the module's name, up to 23              |
|10    |    |The name, with no terminating zero                     |

The runtime features the module needs, such as files or trig, are only
known once its code is written, so they are [EOM](../mne/eom)'s operand
rather than part of the header. A program needs its own and its units'.

### Imports

The imports table follows the header. It is a count byte, then each
library and unit the module uses. The program lists every library and
unit it needs, including those only its units use, each unit after the
units it uses. A unit lists those its `Uses` clauses name, and System.
A library is:

|Size|Contents                                                        |
|----|----------------------------------------------------------------|
|1   |The kind: 1 for a library                                       |
|1+  |The library's name: its length, then the characters             |
|2   |The number of slots in the library's jump table                 |
|    |Each slot's kind: 1 a routine, 2 a variable                     |

The first two slots are the library's initialization and cleanup
routines, then a slot for each routine and variable in its interface, in
order. The program's code generation calls each library's initialization
before the program starts and its cleanup after it ends.

A Pascal unit is its kind, 2, and its name: its length, then the
characters. Its code is in its own file, named `zzi` and the unit's name.

### Frames

The program's global (level 1) stack frame holds the program's own
variables, then each unit's and library's, in the order the program's
startup pushes them. The part a module owns is its frame. The frames
table follows the imports table. It is a count byte, then each unit or
library the module imports that has variables, in that order:

|Size|Contents                                                        |
|----|----------------------------------------------------------------|
|1+  |The module's name: its length, then the characters              |
|2   |The number of its global slots                                  |

A [variable](../variables) operand names the frame its variable is in: 0
for the module's own, or a frame's number in the table, from 1. A global
variable's offset counts from its frame's first slot, so a unit's code
doesn't depend on how many variables the program and the other units
have. The linker works out each frame's first slot from the slot counts
and adds it to the offset.

### Entries

A library's slots and a unit's entries are numbered the same way: 0 is
the module's initialization, 1 its cleanup, then from 2 each routine and
variable in its interface, in order. Code outside the module names an
entry by a label made of the module's name, a period and the entry's
number in decimal: `system.18`, or `myunit.0` for a unit's
[initialization block](../mne/uic). The unit's own code defines its
entries with the same labels: its initialization block, the
[LOC](../mne/loc) of each interface routine and the [DAT](../mne/dat)
block of each interface record or array variable. A unit has no cleanup,
and its other variables are slots in the program's stack frame, so those
entries are never named. No other label has a period.

Every other label is local to its file: two files can use the same one
without meaning the same place. Code generation writes each file's code
to an object file of its own, so a label is never seen outside its
file.

## Operands

An operand can be one of four categories: a literal, a variable reference,
a label, or a memory dereference.

### Literal

A literal is a value such as a number or string. See the [literals](../literals)
topic for more information.

### Variable

A variable reference is used to designate a variable. This operand
includes enough information for the intermediate code to either read the
value of the variable or locate the address to update the value. See the
[variables](../variables) page for more information on how variables are
managed and how they are referenced.

### Label

The label operand is used to define the target of a branch or routine. This
operand can be used to define the location of a label or to look up the
location of the label.

## Intructions

Instructions in intermediate code are very similar to instructions in assembly
language. Most of the instructions perform a task using operands and data on the
runtime stack and leave the result on the runtime stack.

The instructions are represented by a mnemonic, like assembly language. The mnenomics
are grouped by the number of operands, making processing more efficient.

### Instructions With No Operands

The following instructions do not take an operand.

|Mnemonic             |Hex Value|Binary Value|Description                    |
|---------------------|---------|------------|-------------------------------|
|[AND](../mne/and)    |01       |0000 0001   |Perform a boolean AND operation|
|[CNL](../mne/cnl)    |08       |0000 1000   |Clear input buffer to newline  |
|[DEF](../mne/def)    |0d       |0000 1101   |Pops and frees file handle     |
|[DEL](../mne/del)    |07       |0000 0111   |Pops and frees address         |
|[FSO](../mne/fso)    |0c       |0000 1100   |Flush string output buffer     |
|[RTS](../mne/rts)    |0f       |0000 1111   |Returns to a routine's caller  |
|[NOT](../mne/not)    |09       |0000 1001   |Logical not top of stack       |
|[ORA](../mne/ora)    |02       |0000 0010   |Perform a boolean OR operation |
|[ONL](../mne/onl)    |03       |0000 0011   |Output a newline character     |
|[POP](../mne/pop)    |06       |0000 0110   |Pops value off runtime stack   |
|[ROU](../mne/rou)    |04       |0000 0100   |Round a real number            |
|[SSR](../mne/ssr)    |0a       |0000 1010   |Read a string at a subscript   |
|[SSW](../mne/ssw)    |0b       |0000 1011   |Write a string at a subscript  |
|[TRU](../mne/tru)    |05       |0000 0101   |Truncate a real number         |
|[UIR](../mne/uir)    |10       |0001 0000   |Return from a unit's init block|

### Unary Instructions

The following instructions take one operand.

|Mnemonic             |Hex Value|Binary Value|Description                          |
|---------------------|---------|------------|-------------------------------------|
|[ABS](../mne/abs)    |23       |0010 0011   |Calculate absolute value             |
|[AIX](../mne/aix)    |33       |0011 0011   |Calculate address of array element   |
|[ARR](../mne/arr)    |2c       |0010 1100   |Initialize array(s)                  |
|[ASF](../mne/asf)    |38       |0011 1000   |Activate stack frame                 |
|[BIF](../mne/bif)    |31       |0011 0001   |Branch to the label if false         |
|[BIT](../mne/bit)    |30       |0011 0000   |Branch to the label if true          |
|[BRA](../mne/bra)    |2f       |0010 1111   |Branch unconditionally to the label  |
|[BWC](../mne/bwc)    |34       |0011 0100   |Calculate bitwise complement         |
|[CPY](../mne/cpy)    |36       |0011 0110   |Clones memory                        |
|[DIA](../mne/dia)    |25       |0010 0101   |Initializes an array                 |
|[DIR](../mne/dir)    |21       |0010 0001   |Initializes a record                 |
|[EOM](../mne/eom)    |3d       |0011 1101   |End of the module                    |
|[INP](../mne/inp)    |26       |0010 0110   |Reads and stores a value from input  |
|[LOC](../mne/loc)    |2e       |0010 1110   |Sets the target for the label        |
|[MEM](../mne/mem)    |3a       |0011 1010   |Reads a value from a memory location |
|[NEG](../mne/neg)    |22       |0010 0010   |Negate value at top of stack         |
|[NEW](../mne/new)    |2b       |0010 1011   |Allocate memory from the heap        |
|[OIC](../mne/oic)    |3e       |0011 1110   |Call an overlay unit's init block    |
|[OUT](../mne/out)    |2a       |0010 1010   |Output a value                       |
|[PPF](../mne/ppf)    |24       |0010 0100   |Push stack frame for a routine ptr   |
|[PRE](../mne/pre)    |28       |0010 1000   |Calcuate the predecessor of the value|
|[PSH](../mne/psh)    |27       |0010 0111   |Push the operand to the runtime stack|
|[SAL](../mne/sal)    |3b       |0011 1011   |Set the length of a dynamic array    |
|[SCV](../mne/scv)    |37       |0011 0111   |Converts to a string object          |
|[SQR](../mne/sqr)    |35       |0011 0101   |Calculate the square of a number     |
|[SSP](../mne/ssp)    |39       |0011 1001   |Save the stack pointer               |
|[SST](../mne/sst)    |2d       |0010 1101   |Initialize a string variable         |
|[SUC](../mne/suc)    |29       |0010 1001   |Calcuate the successor of the value  |
|[UIC](../mne/uic)    |3c       |0011 1100   |Call a unit's init block             |

### Binary Instructions

The following instructions take two operands.

|Mnemonic             |Hex Value|Binary Value|Description                               |
|---------------------|---------|------------|------------------------------------------|
|[CCT](../mne/cct)    |4a       |0100 1010   |Concatenate two values into a string obj  |
|[CVI](../mne/cvi)    |50       |0101 0000   |Convert the integer at top of the stack   |
|[DCA](../mne/dca)    |52       |0101 0010   |Assign a whole array or record            |
|[DCF](../mne/dcf)    |51       |0101 0001   |Free an array or record declaration       |
|[DIV](../mne/div)    |43       |0100 0011   |Perform floating point division           |
|[EQU](../mne/equ)    |48       |0100 1000   |Perform an equality comparison            |
|[GRT](../mne/grt)    |44       |0100 0100   |Perform a greater-than comparison         |
|[GTE](../mne/gte)    |45       |0100 0101   |Perform a greater-than-or-equal comparison|
|[LSE](../mne/lse)    |47       |0100 1111   |Perform a less-than-or-equal comparison   |
|[LST](../mne/lst)    |46       |0100 1110   |Perform a less-than comparison            |
|[MOD](../mne/mod)    |42       |0100 0010   |Perform modulus                           |
|[NEQ](../mne/neq)    |49       |0100 1001   |Perform an inequality comparison          |
|[POF](../mne/pof)    |4c       |0100 1100   |Pop the stack frame for a routine         |
|[PUF](../mne/puf)    |4b       |0100 1011   |Push the stack frame for a routine        |
|[SET](../mne/set)    |41       |0100 0001   |Set the value of a variable               |
|[SFH](../mne/sfh)    |4f       |0100 1111   |Set input/output file number              |

### Trinary Instructions

The following instructions take three operands.

|Mnemonic             |Hex Value|Binary Value|Description                               |
|---------------------|---------|------------|------------------------------------------|
|[ADD](../mne/add)    |81       |1000 0001   |Add two numbers                           |
|[BSL](../mne/bsl)    |87       |1000 0111   |Bitwise left-shift                        |
|[BSR](../mne/bsr)    |88       |1000 1000   |Bitwise right-shift                       |
|[BWA](../mne/bwa)    |85       |1000 0101   |Bitwise and two numbers                   |
|[BWO](../mne/bwo)    |86       |1000 0110   |Bitwise or two numbers                    |
|[BWX](../mne/bwx)    |8b       |1000 1011   |Bitwise xor two numbers                   |
|[DAT](../mne/dat)    |8c       |1000 1100   |Define a data segment                     |
|[DVI](../mne/dvi)    |84       |1000 0100   |Integer divide two numbers                |
|[JSR](../mne/jsr)    |89       |1000 1001   |Call a routine                            |
|[MUL](../mne/mul)    |83       |1000 0011   |Multiply two numbers                      |
|[PRP](../mne/prp)    |8a       |1000 1010   |Push a routine pointer                    |
|[SUB](../mne/sub)    |82       |1000 0010   |Subtract two numbers                      |

## Code Generation

Code generation turns most instructions into a call to the runtime, with
the call's operands in the bytes after the `JSR`. To keep the program
short, it holds some instructions back and writes them together with the
next one when the two can be one call:

  - A comparison ([EQU](../mne/equ) to [GTE](../mne/gte)) followed by
    [BIF](../mne/bif) or [BIT](../mne/bit) compares and branches without
    pushing the Boolean. A comparison followed by [AND](../mne/and) or
    [ORA](../mne/ora) combines its result with the Boolean under its
    operands, and can still merge into a branch after that.
  - A push of the address of a global variable or a routine's own
    variable, followed by [SET](../mne/set), assigns to the variable
    directly.
  - The width and precision an argument to `Write` pushes, when both are
    byte literals, are loaded by [OUT](../mne/out) rather than pushed and
    popped.
  - A call's [JSR](../mne/jsr), followed only by its return label, the
    parameters' [POP](../mne/pop)s and [POF](../mne/pof), is one call
    whose routine pops the parameters and frame when it returns.

Any other instruction writes what is held first, so the program does the
same thing either way.

