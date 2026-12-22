# Project Coding Standards

This is a Pascal compiler and IDE written for the MEGA65 computer in
4510 assembly language. The CC65 assembler is used.

## Project Structure

The compiler consists of a collection of overlays and programs (PRGs). Everything runs natively on a MEGA65 computer or within the emulator (xmega65). Programs are located in `src/apps` and overlays are located in `src/overlays`. Shared runtime code is located in asmlib: `src/lib/asmlib`. This code is used by both programs and overlays.

## MEGA65 Memory Layout

All programs load at the MEGA65's BASIC program address of $2001. All overlays load at $4000, which means only one overlay can be loaded at a time and overlays cannot call into each other. The editor overlay is the exception: it loads at $3B00 (`EDITOR_BASE` in `editoroverlay.inc`, which its Makefile passes to `ld65`), so the editor app and the editortest programs must end below $3B00 (`editor.cfg`, `editortest.cfg`). Nothing else uses $3B00-$3FFF (`plans/editorsplit.md`).

The editor's file screen and directory screen (`filescreen.s`, `dirscreen.s`, `diskdir.s`, in segments `SCRCODE` and `SCRDATA`) aren't in the overlay file. The same link writes them to a second file, `editor.scr`, linked at the screens window, `EDITOR_SCRWIN` ($7E00, in `editoroverlay.inc`), up to $8FFF, and the overlay ends below the window. It goes on the disk as `edscreens`. The editor stays loaded and loads `edscreens` into the window the first time it shows either screen in an `editorRun` (`edscreens.s`): the editor calls them only through `showFileScreenStub` and `showDirScreenStub`. The screens' BSS is in the editor's, so it lasts between visits. `screensLoaded` is cleared on entry to `editorRun`, since the other overlays overwrite the window. A failed load shows "Can't load edscreens" and stays in the edit screen. Nothing may load into the window while code in it is running: the screens never call anything that loads, and a later file sharing the window (search and replace) and the screens must never call each other.

Programs and overlays share a memory heap, managed by `asmlib`. The heap lives in two memory banks, as detailed in the table below.

The ca65 linker configuration files used for the programs and overlays enforce the available sizes in the memory map and will fail with the available size is exceeded.

### Memory Map

|Segment      |Addresses      |Size|
|-------------|---------------|----|
|Program space|$2000 - $3FFF  |8k  |
|Overlay space|$4000 - $8FFF  |20k |
|Editor ovl.  |$3B00 - $8FFF  |21k |
|Asmlib       |$9000 - $BFFF  |12k |
|Memory heap  |$12000 - $1F6FF|53k |
|Reserved     |$1F700 - $1F7FF|    |
|Memory heap  |$42000 - $5EFFF|115k|
|Runtime stack|$5F000 - $5FFFF|4k  |

## Notables

The compiler was formerly written in C. The C code is still in the
repository for reference and historical purposes. All parts written
in C have been replaced by assembly language.

## Build, Test, and Development Commands

  1. `make TARGET=mega65` from the project root builds the entire project.
  2. `make TARGET=mega65` from a program or overlay directory such as `src/apps/compilerasm` or `src/overlays/parserasm` builds just that component.
  3. `make TARGET=mega65 run` from the root directory runs the compiler and IDE in the emulator. The same command from a program directory runs a test environment for that program such as `src/programs/parsertest`. Not all programs have a `run` target. The root's `run` mounts a blank disk, made fresh each time, on unit 9; `runwork` mounts a work disk there instead (`bin/mega65/work.d81`: the marker from `src/shared/mkmarker.py`, `runtimeN` and `themes.dat`), made once and kept until `make clean`.
  4. `make TARGET=mega65 test` from the root runs all tests against all components. This MUST be run after any code changes. asmlib MUST be rebuilt with its memory checks first and without them afterwards (see "Running the Tests").

## Testing Methodology

The project has thirteen test suites, located in `src/apps`, and the
command-line compiler's `prefixtest.sh` (see "Work disks"):

  - tokenizertest
  - parsertest
  - resolvertest
  - typechecktest (see "Typecheck Tests")
  - icodetest
  - tputest (compiled units, see "TPU Tests")
  - memtest (memory heap allocator in asmlib)
  - membuftest (membuf routines in asmlib)
  - runtimetest (the runtime library, see "Runtime Tests")
  - compilertestasm
  - editortest (editor buffer management)
  - themestest (themes overlay: theme files, palette, theme screen)
  - workdisktest (workdisk overlay, see "Workdisk Tests")

Each suite's `make test` goes through `src/apps/testcommon/runtest.sh`, which looks for a `RESULT: PASS` or `RESULT: FAIL` line in an emulator screen dump. New suites should reuse it and `testresult.s`. A fourth argument to `runtest.sh` is an image mounted as unit 9.

### Running the Tests

The tests MUST run with asmlib's runtime double-free checks enabled. These checks are off in the normal build. Running the tests takes three steps:

  1. Rebuild asmlib with the checks: `make -C src/lib/asmlib TARGET=mega65 MEMCHECK=1`
  2. Run the tests from the root: `make TARGET=mega65 test`
  3. Once all the tests complete, whether they pass or fail, rebuild asmlib without the checks: `make -C src/lib/asmlib TARGET=mega65 MEMCHECK=0`

Changing `MEMCHECK` rebuilds every asmlib object. The flags are recorded in `src/lib/asmlib/obj/mega65/asflags`. A `make` without `MEMCHECK` keeps the last setting, because the suite Makefiles run make in asmlib during `make test`. So step 3 must name `MEMCHECK=0`. A clean asmlib build has no checks.

`MEMCHECK=1` defines `__DEBUG__`. With it defined, freeing memory that isn't allocated (such as a double free) executes BRK. Z holds a code naming the routine that found the problem:

|Code|Routine   |
|----|----------|
|$11 |freeDecl  |
|$12 |freeSymbol|
|$13 |freeSymtab|
|$14 |freeType  |
|$22 |heapFree  |
|$23 |verifyHeap|

Code $23 isn't a bad free. With `__DEBUG__` defined, `heapAlloc` and
`heapFree` call `verifyHeap`, which walks the bank's MAT and executes BRK if
the heap's caches (see `memheap.s`) don't match it.

With `__DEBUG__` defined, `heapFree` also fills the block it frees with
`$DD`, so code that reads a block after freeing it gets garbage at once
rather than the old bytes, whatever the heap's layout. A pointer read that
way is `$DDDDDDDD`, which the checks above report as a bad free, or sends
the program off into memory (no result). Three such reads were found this
way: `freeUnits` read `unit::next` after freeing the unit; `astFree` freed
a block's declarations before its statements, whose evaluated types share
the declared types (`evalType.s`); and icodetest freed the program's
symbol table before `icodeWrite`, which reads it. `astFree` now frees
every statement and value first (`astFreeBodies`), `freeUnits` frees every
unit's before freeing any unit, and icodetest frees the table after icode,
as the compiler does.

`testInit` in `testresult.s` points the KERNAL's BRK vector (`$0316`) at a trap. The trap reports any BRK as a test failure, with its code and routine. `testPass` and `testFail` restore the vector. A program that ends without either must call `testRestoreBrk`.

Each suite calls `testMemCheck` right after `initMemHeap`. It frees a block twice. If asmlib was built without the checks, that doesn't execute BRK, and the suite fails with "asmlib has no memory checks". New suites must do the same.

Each suite except memtest calls `testLeakCheck` after its tests. It walks the heap's MAT, and if any block is still allocated it prints the count and size and returns with the carry set. The suite then fails. Blocks the size of the compile-time error message buffer (`initCompilerErrors`, which holds the constants' shared types too) are skipped, because that buffer is never freed. New suites must do the same.

A test that expects a BRK (memtest's bad-free tests do) sets `brkCatch` to its own handler. The trap jumps there, with the code in `brkCode`, instead of failing.

### The CPU stack

The 6502 stack is one page, and the KERNAL keeps data in it below about
$0140. A routine that calls itself once for each item in a list overflows
it on a long list and the program hangs or crashes, often in a later
stage. Array literal elements and routine arguments are chained through
`expr::right`, so a walk over an expression must follow the right in a
loop, not a recursive call (`exprResolve`, `freeExpr`, and the argument
chain in `exprTypeCheck`, which checks each argument on its own with
`parentIsFuncCall` 2). A symbol table is an unbalanced binary tree, so
names declared in order make a chain as long as the table: `freeSymtab`
and `fixGlobalOffsets` keep the nodes to visit on the runtime stack, below
a zero marker, not in calls (resolvertest error test 47 has 258 names in
order). A hang leaves no
screen dump. To find one, fill the stack page below SP with a pattern
before a stage and look for the lowest byte it changed after.

### Uninitialized memory

The emulator zeros RAM at startup, but real hardware doesn't. The test
programs, `mkhdr`, `testhdr` and `treeviewer` start `main` with the
`poisonBss` macro (`src/asminc/poisonbss.inc`). In a debug build it fills the
program's BSS with `$A5`, so code that reads BSS before writing it fails in the
emulator as it would on hardware. In other builds it's empty.

`make DEBUG=1` in one of those app directories makes a debug build. It defines
`__DEBUG__` (see `src/apps/debug.mk`). A suite's `test` target always makes
one, and `testInit` then fails the test if BSS wasn't filled. New programs must
call `poisonBss` and include `debug.mk`. The compiler and editor programs,
overlays and asmlib don't fill BSS. `heapAlloc` zeros every block it returns.

### Editor Tests

`editortest` runs a test build of the editor overlay: `make EDITORTEST=1` in
`src/overlays/editorasm` defines `__EDITORTEST__` and builds `editor-test`
from `obj/mega65-test`. The normal `editor` has none of the hooks. They are
in `editortest.s`, with `.ifdef`s in `editorReadKey`, `editorRun`,
`editorNewFile` and `keybuf.s`, and three more jump table entries
(`editorTestSetup`, `editorTestCleanup`, `editorTestState` in
`editoroverlay.inc`).

A test is a key script and what the editor must leave: the current file's
cursor, `numLines` and lines, then other checks (`CHK_*` in `tests.inc`):
EDITFILE fields, highlighting, the screen's text and its reverse bits and
colors (`CHKATTR`), files on the disk and what
`editorRun` returned. `editorReadKey` takes keys from the script. When it
runs out, the edit buffer is closed and `editorRun` returns, wherever the
editor was waiting. `getline` takes them too: `editorTestSetup` points its
jump table entry at the hook. Scripts are ASCII, as the keyboard sends them,
and the expected text is PETSCII. The `KEYS` and `TEXT` macros switch the
character map. `NEWFILE` opens a new file, a Pascal file if the test says
so, and `OPENFILE` opens a file by its row in the directory screen.
`editorRun` gets an `EDITORCTX` (`editor.inc`): the theme colors and a
pointer to a build result. A test gives it one with `TEST`'s eighth
argument (`BUILD` in `tests.inc`), or gets an empty one, and checks it
with `CHKBUILD`.
The edit screen's cursor blinks while `editorWaitKey` (`keybuf.s`) waits
for a key: `renderCursor` erases and draws it every `BLINK_FRAMES` frames,
counted by the raster passing line 256, and draws it again when a key
comes. It doesn't blink with no file open or in a selection, where erasing
it would un-reverse a selected character. In a script, `CH_TEST_BLINK`
(`BLINK` in `tests.inc`) stands for the period passing, and the end of the
script leaves the cursor as it was, so a check can see it erased
(`tests8.s`).
`editorTestCleanup` frees everything without prompts before the leak check,
the directory screen's list too (`allFiles`), so a script can end in that
screen and a test check what it shows. `CHKBOX` checks box characters
(`BX_*` in `tests.inc`, as `screenToPetscii` reads them).

The tests don't fit in one program. Program N (`TESTPROGS`) runs
`src/testsN.s` from its own disk, made fresh for each run because the tests
change it. Each disk has the files in `files/`, in the order `FIXNAMES` in
the Makefile gives, which is their order in the directory screen. Saving a
file that is on the disk moves it to the end of the directory. The
programs are near $3B00, so new tests may need a new program: program 10
(`tests10.s`) has the build line at 40 columns, where an entry is
`E 12: msg, file` (`narrowHead` in `buildline.s`), the file left out when
it is the current file's, and the file screen and directory screen at 40.
At 40 columns the file screen's box is columns 2 to 37, and the directory
screen has one pane (`dsPanes`), columns 3 to 35, whose Left and Right
move a page; `setScrLayout` (`filescreen.s`) picks each screen's columns
by `screencols` (`scrLayout`).

The editor starts in the mode its `EDITORCTX` gives (`screenMode`,
`SCREENMODE_*` in `editor.inc`) and writes each change back there
(`setScreenMode` in `screen.s`, which `initScreen` and the Esc keys
call), so the app's next `editorRun`, after a compile, the theme screen
or the work disk dialog, comes back in it. The app zeros it once
(`editorloop.s`). A run loses the app's BSS, so the state file `zzstate`
(`editorstate.s`) begins with `STATE_VERSION` ($81: the older file began
with its count of files, which never gets that high) and the mode, and
is written when a file is open or the mode isn't 80 by 25. One of
another version is deleted unread. A test's flags give the context's
mode (`F_MODE40`, `F_MODE50`, `F_MODEBAD`); `CHK_MODE` checks what the
editor left there, `CHK_ROWS` checks `screenrows` and `CHK_DISKBIN` a
file's bytes, zeros and all. These tests are program 11 (`tests11.s`),
where each test that writes `zzstate` comes right before the one that
reads it. Program 7 ends 4 bytes below $3B00, so a harness change that
adds code needs room made first.

Program 9 (`TWODISKPROG`) also gets a work disk on unit 9, `work.d81`,
with `files/workhello.txt` as its `hello.txt`. Its tests have `F_TWODISK`,
which sets `workDevice` to 9 for the test; `CHK_DISK` and `CHK_NOTONDISK`
then look at the work disk. `SYSFILE` opens a file from the system disk's
directory (F1, then D). The program fails if its system disk's SHA-256
changed (`SYSSUM`, `CHECKSYS` in the Makefile).

`buildtest` (`src/buildtest.s`), run first, doesn't use the overlay. It
links the editor app's `builderrors.s`, which keeps the IDE's build
result (`buildresult.inc`), calls `logError` and `logWarning` as the
compiler would and checks the bytes of `buildResult`.

`make TARGET=mega65 coverage` in `src/apps/editortest` runs every program
against copies of the overlay with probes in them (`cov/mkcov.py`) and lists
the lines that never ran in `bin/mega65/coverage.txt`. The probes don't all
fit in the overlay at once, so the files are instrumented in sets
(`COVFILESn`). A set that no longer fits fails to link and must be split.
The probe counters (`COVMAP`, `COVSIZE` 160 bytes) are at $8F60, the top
of the overlay space. The instrumented screens don't fit the real window,
so each set is linked twice: the first link measures the screens, and the
second puts the window right below the map and ends the overlay at it
(`cov/editorcov.cfg`). `edscreens` loads at its own address, so the
window can move. A set has at most 160 probes (`mkcov` checks, and prints
each set's count): the map was a page until the editor grew and twelve
sets stopped fitting, and the 96 bytes it gave back are room for about
18 probes. About 150 fit in the overlay and the window together; set 6,
with 151, has 7 bytes to spare. The 22 sets hold at most 151, most under
140; editor.s, editbuf.s, screen.s,
dirscreen.s, clipboard.s and filescreen.s are split at procs.
Like `test`, it needs asmlib built with `MEMCHECK=1`.

A line longer than the screen scrolls sideways: `EDITFILE::colOff` is the
line's first column on the screen. `editorHScroll` (`screen.s`, from
`editorScroll`) moves it when the cursor leaves the screen,
`HSCROLL_STEP` (`editor.inc`) past the edge, but never past
`MAX_LINE_LENGTH + 1 - screencols`, the most the cursor needs (41 at 80
columns, 81 at 40): from 0 it steps to 17, 34, then 41. A `colOff` past
that (scrolled at 40 columns, then Esc 8 or Esc 5) is taken as the most,
so it comes back. Esc 4 (`CH_40_COLS`) is 40 by 25
(`plans/editor40col.md`); a mode change closes the edit buffer. The
screen checks step rows by the VIC's line step ($D058, `screenAddr` in
`main.s`), so they read a 40-column screen as shown, and `CHK_COLS`
checks `screencols`, the state table's sixth entry. When it moves, the edit
buffer is closed and every row drawn again from the file. Every drawing
routine (`editorDrawRows`, `renderBuffer`, `editorHighlightSelection`,
`renderCursor`) starts at `colOff`. The tests (`tests2.s`, `tests4.s`,
`tests5.s`, `tests6.s`, `tests7.s`, `tests8.s`) scroll `long.txt`'s first line
(`OPENFILE 7`), 130 characters cut to a full 120. `editBuf` has a byte
for a full line's zero. The test programs are near $3B00: a full line
in a key script and again in a test's lines is 240 bytes, so `typeLong`
(`tests5.s`) also checks Ins and Tab on a full line, and `joinLong` both
joins that fail and that fit.

### Themes Tests

`themestest` runs a test build of the themes overlay: `make THEMESTEST=1`
in `src/overlays/themes` defines `__THEMESTEST__` and builds `themes-test`
from `obj/mega65-test`. The normal `themes` has none of the hooks. They
are in `themestest.s`, with an `.ifdef` in `getKey` (`keybuf.s`), and ten
more jump table entries after the two real ones (`themes.inc`).

A test names a fixture to copy to `themes.dat` and one to `themes.def`
(or `NOFILE`), then runs steps: calls into the overlay (`OP_*`) and checks
(`CHK_*`), listed in `tests.inc`. Before a test the program scratches both
files, copies the fixtures with the DOS `C:` command and resets the
palette; after it, it frees the list and runs the leak check.
`OP_SCREEN` runs the theme screen with a key script (ASCII, as the
keyboard sends it). The screen opens in the theme list and only returns
on F1, so a script starts with Return and ends with F1. A script that
runs out fails the test, except under `OP_SCREENOUT`, which expects it
to, so a check can look at the screen while it waits.
The theme screen draws 80 wide from $0800 (`getScreenRowPtr`), so its
`initScreen` sends the KERNAL editor Esc 8 first: the editor may have
left 40 columns or 50 rows. `OP_ESC` sends Esc and a character to set a
mode first, and `CHK_VIC` checks the line step, character count and
screen RAM's address (`after40`, `after50`).

The fixtures are made by `mkthemes.py` from `files/*.txt`, with the
options in `<name>_ARGS` in the Makefile (bad versions, truncated files,
version 0). `CHK_FILE` compares `themes.dat` with a fixture, so the bytes
expected after a save are `.txt` files too. Keep them ASCII and out of the
`petcat` rule. A CBM disk can't hold an empty file, so the one-byte
`onlysel` fixture stands in for one. A new fixture goes in `FIXTURES`.

### Workdisk Tests

`workdisktest` runs from a system disk on unit 8 (the program, asmlib, the
`workdisk` overlay, `runtimeN` and `themes.dat`) with `work.d81`, a blank
disk, on unit 9. Both images are made fresh for each run. The tests in
`tests` (`main.s`) run in order, each leaving unit 9 as the next expects:
it is made a work disk, then its marker and `runtimeN` are replaced and
scratched. A test that needs the system disk without a file renames it
there and back. Unit 11 (`NODEV`) is one nothing answers on. Every test
starts in single-disk mode (`workDevice` = `sysDevice`).

The disk has the overlay's test build (`make WORKDISKTEST=1` in
`src/overlays/workdisk` builds `workdisk-test`), with the hooks in
`wdtest.s`, an `.ifdef` in the dialog's `getKey`, and three more jump
table entries. The startup tests (`tDlg*` for the dialog, then `tStart*`
for `wdStartup`, last) give `wdTestSetup` a key script (ASCII, as the
keyboard sends it) and run `wdTestRun` (A 0 for the dialog, else `wdStartup`), which returns
with the carry set if the script runs out before the dialog returns. A
`wdStartup` test that must not show the dialog gives it no keys. Each
code the dialog shows is logged (`wdTestState`), and a test checks the
log and `workDevice`. Units 10 and 11 answer nothing, so only unit 9 can
be found; `tStartNone` makes unit 9 the system device for a moment, so
nothing answers.

### Parser Tests

`parsertest` runs four kinds of test. `tests/testN.pas` (N to `NUM_TESTS`
in `runtests.s`) holds a program and, in its header comment, the AST dump
the parser must make for it. `errortests/errorN.pas` is a program with an
error. A line of its header comment names the first error the parser must
report and its line: `Error Test 12 - expect errInvalidExpression on line
9`. `mkerrortests.py` makes the table of them, so the tests must be
numbered 1 to N with none missing. `lines.pas` (`runlinetest.s`) checks
declaration line numbers, and `dirs.pas` (`rundirtest.s`) the stack size,
runtime mode and `$Expect` handlers the compiler gets. Every `.pas` file in
`tests` and `errortests` goes on the disk.

A failed error test doesn't stop the others: the failures are listed at
the end and the suite fails after the leak check. A test that hangs the
parser times out before the emulator saves the screen, so nothing says
which one. Run some of them to find it:
`make TARGET=mega65 test ERRTESTS="-D FIRST_ERROR_TEST=50 -D LAST_ERROR_TEST=60"`.

Every error the parser reports has an error test, and so do the ways a
file can end too soon. A parser loop that stops at a bad token must take
a token or end at the end of the file, or it hangs. `doResync`
(`resync.s`) returns at once when the token is in one of its lists.
Otherwise it reports errUnexpectedToken and skips to a token in a list, a
period or the end of the file. It never skips a period.

`make TARGET=mega65 coverage` in `src/apps/parsertest` runs the tests
against copies of the parser with probes in them (editortest's
`cov/mkcov.py`) and lists the lines that never ran in
`bin/mega65/coverage.txt`. The probes don't all fit in the overlay at once,
so the files are instrumented in sets (`COVFILESn`). A new parser file must
go in a set, and a set that no longer fits fails to link and must be
split. Like `test`, it needs asmlib built with `MEMCHECK=1`.

### Resolver Tests

`resolvertest` runs two kinds of test. `tests/testN.pas` holds a program
and, in its header comment, the symbol table dump the resolver must make
for it. `runTests` runs 1 to `NUM_TESTS` (`runtests.s`) and `main` runs
0 and 8 to 11. `errortests/errorN.pas` is a program with an error. The
table in `runerrortests.s` gives the line of its first error, the error
and the number of errors (`NUM_TESTS` there too). The parser's errors
count. A failed program test names its first error and line.

In a function's body its name finds the result, a declaration the parser
makes (`TYPE_FLAG_ISRETVAL`). A call (`isRtnCall`) looks the name up again
in the parent scope and makes that symbol, the function's, its node, which
icode names the call by. Keeping the result's gave a function that calls
itself an undefined `rtnenter` label at link time (compilertestasm's
`ovlrun` recurses in a program, a unit and an overlay).

A name in an expression is reported by `exprResolve` alone, once.
`getRecordSymtab` and the routines it calls return NULL for a name that
isn't declared. A field with no record table isn't looked up: if
resolving its left reported an error (`resolverErrors`), that's the
only one, and otherwise the field is reported.

The harness resolves as the compiler does: `initStandardRoutines` before
`injectSystemUnit`, and the program's scope is freed with `freeSymtab`.

A unit can use another unit (`Uses` in its interface). The parser adds a
unit to the units list once, however many modules name it (`addUnit`).
`injectUnit` skips a `Uses` in the interface: it makes the other unit
visible in the unit, not in its importers, and has no symbol in the unit's
table (it was `errMissingUnitDeclaration`). The variables `injectUnit` puts
in a unit's table get their slots from `fixGlobalOffsets`, which
`setUnitOffsets` runs on every unit's table once all are numbered; it was
only run on the program's, so a unit read another unit's variables at
level 0, offset 0. icodetest 44 and compilertestasm's `unituses` check this.

The parser adds a unit when a module first names it, so a unit only
another unit uses comes after it. `resolveUnits` first reorders the list
(`orderUnits`): each unit after the units its `Uses` name, depth first, the
rest in their order, so the program's own units keep its `Uses` order and
System stays first. Resolving, type checking, slot numbering, the init
calls and the imports all follow the new order, which the apps take back
with `getResolverUnitsList`. icode's imports table lists every library in
the units list (`icodeImports.s`), so a library only a unit uses is linked
with its init, cleanup and jump table. icodetest 45 and compilertestasm's
`unitlib` (set 1's first program) check this.

Only a variable takes a slot. `setVarOffset` (`setDeclOffsets.s`) numbers
a `DECL_VARIABLE` and leaves a constant its level and offset 0, so a
scope's slots, a unit's `slots`, a frame's count and a TPU's slot count
count variables alone, and a library with only constants (Sound, Screen)
has no frame. A constant once took a slot like a variable, which cost 4
bytes of runtime stack and a push at startup each: the split Hangman's
modules held 110 level 1 slots, 87 of them constants, which was 440 of
its 512-byte stack, and a routine's frame ran into the heap's MAT
(`plans/constslots.md`). icode writes a constant's value where it's used
(see "Icode Tests"). resolvertest 3, 9 and 11 and error test 48 and
compilertestasm's `manyconsts` (300 constants) check this.

A symbol for a declaration (`resolveDeclarationName`), a parameter
(`paramListResolve`) or a unit's interface (`injectUnit`) shares the type it
was made from and has `SYMBOL_FLAG_SHAREDTYPE`, so `freeSymbol` leaves the
type alone. Declarations outlive the symbol tables (`astFreeBodies` frees
only statements and values, and units are freed last). A change to a
declaration's type is a change to its symbol's. When `resolveDeclared`
replaces a declaration's type it moves the symbol to the new one, unless
the old type's base is an enumeration: then the symbol keeps the old type
and owns it.

An expression's `evalType` is a shallow copy (`cloneEvalType` in asmlib):
it owns its name and a subtype with `TYPE_FLAG_ISTEMP`, and shares the
rest. Free it with `freeEvalType`, not `freeType`.

`getTypeSize` doesn't keep ptr1: a record's size leaves it on the last
field's type. A write through ptr1 after it once gave a record's last field
the record's size.

A symbol table node (`TREENODE`) is only as long as its key, which is its
last member. `compareKeys` moves ptr1 to the key and back.

`make TARGET=mega65 coverage` in `src/apps/resolvertest` runs the tests
against a copy of the resolver with probes in it (editortest's
`cov/mkcov.py`) and lists the lines that never ran in
`bin/mega65/coverage.txt`. Every file is in one set (`COVFILES1`); split
it as parsertest does if it stops fitting. Like `test`, it needs asmlib
built with `MEMCHECK=1`. The lines left are ones no source can reach,
such as a lookup in a record's table that `exprResolve` never asks for.

### Typecheck Tests

`typechecktest` runs two kinds of test. `tests/testN.pas` (N to
`NUM_TESTS` in `runtests.s`) holds a program and, in its header comment,
the AST dump the type checker must make for it. `tests/errorN.pas` (N to
`NUM_TESTS` in `runerrortests.s`) marks each error and warning it must
report with a `$ExpectError` or `$ExpectWarn` directive on that line. An
error reported twice on a line is expected twice. A test with no
directives must check without an error. The harness type checks after
resolver errors, which the compiler doesn't, so the resolver's errors
count too.

The parser only takes a directive in a statement. One between two case
branches or in a declaration is an error, so a case branch with one is a
compound statement, and a declaration with an error is in a one-line
routine whose statements hold the directive. Errors in a routine's
heading are reported on its `Procedure` line.

`make TARGET=mega65 test TESTSEL="-D FIRST_TEST=1 -D LAST_TEST=0 -D
FIRST_ERROR_TEST=14 -D LAST_ERROR_TEST=14"` runs only those tests (a first
test after the last runs none). The screen dump only shows the last
screen, so a failing test is easier to read alone.

`make TARGET=mega65 coverage` in `src/apps/typechecktest` runs the tests
against copies of the type checker with probes in them (editortest's
`cov/mkcov.py`) and lists the lines that never ran in
`bin/mega65/coverage.txt`. The probes don't all fit in the overlay at
once, so the files are instrumented in sets (`COVFILESn`). A new file
must go in a set, and a set that no longer fits fails to link and must be
split. `exprTypeCheck.s` and `checkFuncProcCall.s` are too big for one
set, so they're split at procs across sets (`exprTypeCheck.s:-saveEvalType`).
A set fits only about 240 probes, since the overlay itself is near 18k.
`mkcov` prints each set's count. Changing the sets needs a fresh
`obj/mega65/cov*`, because a set's stamp doesn't depend on the Makefile. Like `test`,
it needs asmlib built with `MEMCHECK=1`. The lines left are ones no
program can reach, such as checks for undefined names that the resolver
reports first.

The overlay keeps its common sequences in `typecheck.s`: `loadQPtr1` to
`loadQPtr4` load Q from a pointer plus Z (`loadStackValue` from the
stack), `followPtr1` loads it and stores it in ptr1, `calcTypeBlockAddr`
gives the stack's address plus A, and `typeErrIncompatible`,
`typeErrInvalidType` and `typeErrParamCount` report those errors. Use
them, not the inline code: the overlay is near its 20k limit. Read and
Write (`checkReadWriteCall.s`) share one stack frame and its checks of
arrays, records, files and the file's type.

`getBaseType` changes ptr1, ptr2 and ptr4, and `pushQ` doesn't keep Q.
Several bugs were a pointer used after one of them.

A cast by a type keyword (`Byte(x)`) is an `EXPR_CAST` the parser makes
with its `evalTypeKind`, and `evalCast` gives it that type and its size.
It once gave it none: only an assignment, which reads the node's kind
(`isAssignmentCompatible`), took it, so a cast as an argument
(`Chr(Byte(w))`, `Write(Byte(w))`) or in a comparison was an error. Error
test 24 and compilertestasm's `typecast` check this.

The runtime's conversion to a smaller integer (`convertType`) leaves the
value's upper bytes, and a Pascal routine's argument isn't converted to
its parameter's type (only a library's is), so a larger parameter read
them: `Twice(Byte(l))` with l -2 passed $FFFE to a Word. icode's
`exprCast` converts a cast to a smaller integer again, to Cardinal or
LongInt by its sign, which clears or sign-extends them (icodetest 23).

### Icode Tests

`icodetest` runs `tests/testN.pas` (N to `NUM_TESTS` in `runtests.s`).
Each holds a program and, in its header comment, the intermediate code
dump it must make. `expectedFeatures` in `runtest.s` lists the runtime
features (`RTF_*`) each test must find. The tests in `unitTests`
(`runtests.s`) resolve and type check their units as the compiler does:
the ones that call System routines or use `iclib.pas` (a library) or
`icunit.pas`. Every `.pas` file in `tests` goes on the disk.

A test whose source is a unit is compiled on its own (unit mode), as a
unit will be compiled to its TPU. `checkUnitMode` (`runtest.s`) sees the
root is a unit, and the resolver's `addModuleUnit` puts it at the end of the units list
after `injectSystemUnit`, so `resolveUnits`, `setUnitOffsets` (from slot
0) and `typeCheckUnits` treat it as in a program compile; the program's
own `declResolve`, `setDeclOffsets` and `declTypeCheck` are skipped. It
must go in after `injectSystemUnit`: the parser gives the first module it
parses a `Uses` of System, and `injectSystemUnit` gives every unit in the
list another, which injected System's interface twice and leaked 33
symbols. icode sees the root is a unit (`writeUnitMode`) and writes only
the unit's own file, and dumpicode's `dumpUnitIcode` dumps it. A unit's
code is written with its own symbol table entered (`icodeUnitFile`), in
either mode, so both write the same: test 46 compiles `Test46` on its
own, and its dump is the same as `Test46`'s file in test 47's.

`make TARGET=mega65 savedump TESTSEL="-D FIRST_TEST=n -D LAST_TEST=m"`
writes the dump of each selected test to `bin/mega65/dumpN.txt` in place
of comparing it, for a new test's header. Check every line of it before
using it: the header is the specification. `TESTSEL` works with `test`
too.

`make TARGET=mega65 coverage` in `src/apps/icodetest` runs the tests
against copies of the icode overlay with probes in them (editortest's
`cov/mkcov.py`) and lists the lines that never ran in
`bin/mega65/coverage.txt`. The probes don't all fit in the overlay at
once, so the files are instrumented in sets (`COVFILESn`). A new file
must go in a set, and a set that no longer fits fails to link and must be
split. The overlay is near 19.5K, so a set holds only about 95 probes.
The 34 sets are packed to 85, and a file too big for one is split at its
procs (`icodeExpr.s:exprAdd-structAssign`). `icodeExprPvt`, the dispatch
on an expression's kind, has 114 probes and fits in no set, so it isn't
instrumented. Like
`test`, it needs asmlib built with `MEMCHECK=1`. The lines left are ones
no program can reach, such as defaults for kinds no caller passes and
cases the type checker rejects.

A unit's variables are level 1 slots after the program's, unit by unit in
the units list's order. The resolver numbers them in that order
(`setUnitOffsets.s`). Within a unit the interface's come first, then the
implementation's (`setDeclOffsets.s`, and `unitVariables` pushes them so),
so a program that has only a unit's interface (its TPU) numbers them the
same. `setDeclOffsets` skips a `DECL_USES` entry, so the
offsets come from that one pass. A library's variables are pushed by the
program's startup. A Pascal unit's are pushed by its own init block
(`icodeUnitInit`): `LOC`, the variables, then `UIR`, written before the
unit's routines. The startup calls it with `UIC`. Codegen makes `UIC` a
6502 `JSR` and `UIR` an `RTS`, since a routine's stack frame would pop
the slots. icodetest 39 and compilertestasm's `unitinit` check this.

A constant has no slot (see "Resolver Tests"). A use of one is its value
(`constValue` in `icodeExpr.s`, the literal chosen by the constant's
type), and `exprName` returns the constant's type as its kind, so nothing
pushes or frees one or counts it in a routine's cleanup
(`icodeVariableDeclarations`, `countLocals`). A String constant is `PST`
(`IC_PST`), a literal whose first byte is its length: its uses take a
String's path and kind from the type checker, and a plain literal has no
length byte. Codegen puts it with the literals, and dumpicode shows it
without the length byte. The type checker refuses `@` of a constant
(`evalAddressOf`, `errInvalidIdentifierUsage`). icodetest 51,
typechecktest error test 27 and compilertestasm's `constants` and
`unitconsts` check this.

The resolver records each unit's first slot and count in its `unit`
(`firstSlot`, `slots`), and the apps pass the program's own count to icode
(`setIcodeGlobalSlots`, from `setDeclOffsets`) for the header. icode
writes a frames table after the imports (`icodeFrames.s`): each unit or
library with slots that the module imports, in the units list's order,
with its count. A variable operand has a fourth byte, its frame: 0 for the
module's own, or a frame's number in its file's table from 1. `icodeVar`
makes a level 1 offset in a unit's range relative to the unit's first slot
(`frameOf`). Codegen writes the byte with a `LINKADDR_FRAME` relocation
against the import `name.frame` (`frames.s`), and the linker defines that
as the program's slots plus the counts of the frames before it (`frames.s`
in linkerasm) and adds it to the byte. A unit then needs no base it can't
know when compiled on its own. dumpicode shows the header's count, a `FRM
name slots` line for each frame and the frame's name after a variable
operand.

Each module has its own icode file. icode writes the program's,
`zztmpicode`, and each Pascal unit's own, `zzi` and its name
(`ICODE_UNIT_PREFIX`), from `icodeUnitRoutines`, on logical file 3 while
the program's stays open on 1, in the program's scope. A unit's file has
its header (kind unit, its own slots), its imports and frames (`moduleUnit`
and `inModule` in `icodeFrames.s`: the units its `Uses` name, and System),
its init block and routines, its data segments (`icodeKeepData`) and its
`EOM` with its own features (`icodeKeepFeatures`; `getRuntimeFeatures`
still gives them all). The program's imports list each unit
(`ICODE_IMPORT_UNIT`). Codegen reads the program's file, then each unit's
in the imports' order (`genUnits`), each into its own object file (see
"Object file"), skipping a unit's imports and reading its own frames
(`beginUnitFrames`). Frame 0 in a unit's file is relocated against its
own `name.frame`. dumpicode dumps the program's file, then each unit's. A DOS
command (`doesFileExist`, `scratchFile`) closes the command channel,
which closes every open file, so icode erases the old unit files before
it opens any (`icodeEraseUnitFiles`) and codegen deletes the icode files
only once the code file is closed (`deleteIcode`).

A variable operand's offset is one byte, so a scope has at most 256 slots,
and level 1 is one scope for the program and all its units. `setVarOffset`
(`setDeclOffsets.s`) reports `errTooManyVariables` at the variable that
takes offset 256, once per scope. `setUnitOffsets` reports a unit's in the
unit's file and puts the caller's file name back. A unit loaded from its
TPU has only its interface's variables to number, so the linker checks
the frames' sum too (`checkSlots` in linkerasm's `frames.s`, before
layout) and reports `errTooManyVariables` with no line. resolvertest
error tests 47 and 48 and compilertestasm's `slots256` (set 1's first
program, all 256 slots used), `toomanyvars` (an error test, its unit's
interface over) and `toomanyimpl` (its unit's implementation over, which
only the linker sees) check this.

### TPU Tests

`tputest` compiles each `tests/testN.pas` (N to `NUM_TESTS` in
`runtests.s`), a unit, to its TPU as `compilerasm` does (`runtest.s`),
using icodetest's loaders and compilerasm's `initTpu` and
`tokenizeAndParseUnits` (vpath and a rule of its own in the Makefile).
The TPUs stay on the disk, so a later test's unit loads an earlier
test's unit from its TPU: 6 uses test 1's, 7 test 2's (and the units it
lists) and 8 `TpuCrc`'s, which has no source on the disk. A test whose
source is a program is compiled to icode as icodetest compiles one and
dumped with `dumpIcode`, which dumps a unit loaded from its TPU from the
TPU: test 9 uses tests 1 and 2's, and test 10 takes the addresses of
test 1's routines. A unit's header comment holds the dump dumpicode's
`dumpTpu` must make: a `TPU` line (versions, flags, the
source's CRC as `xxxx` and the interface's CRC), a `USE` line for each
used unit with its CRC, the interface section's length and record count
(`INT`), the icode section's length (`COD`) and the icode as
`dumpUnitIcode` dumps it. `checkTpu` (`checktpu.s`) then checks what the
dump can't: the source's CRC against the source file, the interface's
CRC against the section's bytes, and the icode section's length against
the rest of the file. It keeps each test's interface CRC and checks the
pairs in `crcPairs`: tests 3 to 5 are one unit, and 4 changes only its
implementation (same CRC) and 5 its interface (different).

The interface records hold line numbers, so a header whose dump changes
length moves the interface and changes its CRC, and a unit that uses it
sees the new one. Tests 3 to 5 keep their headers the same length.
`make TARGET=mega65 savedump` works as in icodetest. A new test's header
takes two passes: paste the dump in, save again and paste once more,
since the first paste moves the lines. `TESTSEL` works as in icodetest.
Once every test passes, `main` clears the screen before the result:
twelve tests' lines filled it, and `-prgexit` then missed the return.

Each test, once its source and units are parsed or loaded, checks that
every constant has its kind's shared type (`checkconst.s`, see "Constants'
types"). Test 16 has constants of every kind (its `INT` count has one type
record a kind), and test 17 uses them from its TPU and Sound from
`files/oldsound.hdr`, a header written before the types were shared,
whose constants each have a type record.

In icode, `isRead` 0 asks an expression for the address of what it
names, to write to or pass by reference, and 1 for its value. A
function's result in its own body is `PSH RET`, the result's address, so
reading it adds `MEM` as a Var parameter's does (icodetest 48, `strcomp`'s
`Own`); without it `Length(F)` read the pointer's low byte. An array in a
record, like a record in one, is at its field's address, so reading it
adds no `MEM` (unless dynamic): its low bound was taken for its address.

A record or static array is passed to a Pascal routine's Var parameter
by its data's address (`isRead` 1, `passByReference` and
`isStructByAddr` in `icodeRoutineCall.s`), and `exprName` reads such a
parameter as a value parameter (`VDR`, no `MEM`). An element or field
has no slot, so the slot convention (`isRead` 0, then `VVR` and `MEM`)
dereferenced its first two bytes: `t.id := 5` with `t` bound to
`list[3]` wrote through garbage. A library's Var parameter of a record
or static array gets the data's address too (`plans/libvarstruct.md`):
it once got the slot, so an element or field gave the library its own
address and the library took its first two bytes for the data's
(`DefineChar(65, glyphs[2])`). The libraries read it as a value
parameter, with no dereference. A dynamic array, whose block
`SetLength` and an assignment replace, still gets the slot. icodetest
13, 49 and 52, compilertestasm's `libtest`, `libtest2` and `fontstest`
check this.

`icodeRecordInit` leaves `heapOffset` past the record. Its
`embeddedRecord` (a record field) puts it back, as `embeddedArray` does,
since the field loop adds the field's size itself; before, every array
and record after a record field had its block's heap offset that much
too far, and indexing it was a range error (icodetest 10, 38 and 49).
An array of records relies on the advance between its elements.

Each expression routine in icode returns its result's kind in A, which a
comparison or operation over it writes as its operand's kind. A routine
that returns without setting A hands its caller garbage: comparisons
(`icodeCompExpr`) and `And`/`Or` (`exprAndOr`) returned the low byte of a
heap address, so `(a < b) <> (c < d)` got kinds that changed with the
compile's heap layout. One came out `$0A` (a literal's), and the runtime
compared the Booleans as strings in zero page, which differs between the
emulator and a MEGA65. icodetest 48 checks both. The
address of `p^` is p's value. A record variable holds its heap address,
`@rec` is that address, and a record in an array or record is inline, so
reading a whole record never reads memory (`MEM`).

### Heap Tests

`memtest` checks block addresses and exact MAT entries. When you change `memheap.s`, run `make TARGET=mega65 coverage` in `src/apps/memtest`. It runs the tests against a copy of `memheap.s` with a probe at every basic block (`cov/mkcov.py`) and lists the lines that never ran.

asmlib's heap (`plans/compilermem.md` phase 3) takes the first free
block large enough, from a hint at or before the first free entry
(`hintPtr`), and walks only if the request is no larger than `maxFree`,
an upper bound on the largest free block that a walk finding none makes
exact. A larger block is split: the rest goes into the spare entry
($00 $80) after it, or a new entry the rest of the MAT moves down for
(`insertEntry`, which moves the checkpoints after it back an entry), or,
if the MAT has no room or the rest is under `MIN_SPLIT`, stays with the
caller's block. `heapFree` merges a block with the free blocks on either
side (`mergeFree`): the first takes the run and the rest become spares,
so two free blocks are never next to each other unless they add up to
$8000 or more. Splitting such a block leaves its rest next to the other,
so the rest is merged too (`mergeRest`): without that, `verifyHeap` found
the pair in set 5's compile of screentest2 (memtest 12 checks it). A walk
of the MAT must skip spare entries (`testLeakCheck` does). With `__DEBUG__`, `verifyHeap` checks the hint, `maxFree` and the
merging too. The heap once reused only a free block of exactly the size
asked for, and merged and split only after a defrag when it was full.

The heap keeps statistics in every build (`plans/compilermem.md`): the
bytes and blocks allocated, the span (each bank's blocks up to its last,
free or not, and its MAT) and the peak of each since `clearMemHeap` or
`resetHeapPeak`. `getHeapStats` gives their address (`HEAPSTATS` in
`heapstats.inc`). `heapAlloc`, `heapFree` and `trimFreeBlocks` keep them.
A compile runs out of memory when the span reaches the capacity (173806
bytes) and no free block is as large as the request. memtest 23 checks
them. asmlib's debug build is within 10 bytes of its 12K (it was 3 over
at `3856bbb4`; `heapFree`'s check now reloads the block from ptr2).

### Membuf Tests

`membuftest` tests the membuf routines (`src/lib/asmlib/src/membuf`). A
membuf is a header and a chain of 50-byte chunks. Each test keeps a model
of its membufs: their bytes, position and used. `WRITE`, `READ` and `SEEK`
do the same to the membuf and the model, `CHECK` walks the chunk chain
itself and compares it and the header with the model, and `CHKCUR` checks
which chunk is current and `posChunk`. Two membufs can be open at once
(`SELECT`). `TESTSEL="-D FIRST_TEST=n -D LAST_TEST=m"` runs only those
tests (remove `obj/mega65/main.o` first).

A position at the end of a chunk is in that chunk, with `posChunk` 50, so
`setMemBufPos` to the capacity still has a current chunk, and a position
past the last chunk is the capacity. A membuf with chunks always has a
current chunk. A write that runs into a chunk already there takes the rest
of the caller's bytes, not the first ones again.

`make TARGET=mega65 coverage` in `src/apps/membuftest` runs the tests
against instrumented copies of the membuf files (editortest's
`cov/mkcov.py`) linked into the test program, with `cov/covpatch.s`
pointing asmlib's jump table at them, and lists the lines that never ran in
`bin/mega65/coverage.txt`. Every line runs. Like `test`, it needs asmlib
built with `MEMCHECK=1`.

### Runtime Tests

`runtimetest` tests the runtime library (`src/lib/runtime`) directly, not
through compiled programs. It is a chain of suites, one PRG each
(`SUITES` in its Makefile, in the order they run), so the tests never have
to fit in one program. A suite is `src/<suite>` with a `suiteMain` that
returns when its tests pass, linked with the harness in `src/common` and
the runtime files in `<suite>_RT`, assembled from the runtime's sources
with the runtime's flags. `start.s` runs the suite and, if it passes,
copies a loader to $1600 that loads the next and jumps to $2011; the last
prints `RESULT: PASS`. A failed check stops the chain on its screen. The
PRGs share a block at $1D00 (`rtt.inc`): the loader's flag, the count of
suites passed and BASIC's zero page $04-$65, which the first PRG saves and
the chain puts back. The Makefile writes each suite's name and the next's
(`suiteinfo.s`). Nothing loads asmlib, so `testMemCheck` and
`testLeakCheck` don't apply.

`rterror.s` stands in for the runtime's `runtimeError`. A test arms a
catch (`CATCH_RTE` in `rterror.inc`); the error jumps to it with the stack
pointer restored and the code in `rteCode`. An error without one fails.
A suite has $7000-$8FFF (`TESTMEM`) to itself. `runtime.inc` can't be
included in a suite: under `--cpu 4510`, `sp` is a register.

Runtime code that calls through the jump table (`rtHeapAlloc` and the
like) needs one at `RT_BASE` ($2028). The entry at $2011 only jumps, so a
suite can put entries in the `JMPTBL` segment, which `runtimetest.cfg`
places there (the `decl` suite's `jmptbl.s`). A suite can also stand in
for a linked file's imports it never calls (`decl`'s `stubs.s`), rather
than link their files.

The `decl` suite tests `assignDecl` (`decl.s`) and the free and clone
routines it calls. Its scripts (`decl.inc`) build records and arrays in
the heap with the declaration blocks icode writes, assign them, check
every field, that each string was copied, that changing the source
leaves the target alone, and that the heap is empty once both are
freed. A file member shows whether a clone ran (it marks the copy), which
the self-assignment tests use.

The `heap` suite tests `memheap.s`. Each test is a script (`tests.s`,
language in `heap.inc`) that checks every address and the exact MAT, and
that `heapAlloc` changes only ptr1 to intOp32 in zero page and `heapFree`
only ptr1 and ptr2. The `STRESS` tests allocate and free at random, tag
each block and check the MAT after each step. `make TARGET=mega65 test
BUGS=1` adds the tests of known bugs (`KNOWN_BUGS`, none now); `TESTSEL`
works as in membuftest. `make TARGET=mega65 coverage` runs each suite with
a `<suite>_COV` list against instrumented copies of those files and lists
the lines that never ran in `bin/mega65/coverage-<suite>.txt`. Every line
of `memheap.s` runs.

### Compiler Tests

`compilertestasm` runs as eight sets. Sets 1 to 3 split the tests because all the compiled programs don't fit on one D81. A set's D81 also needs free space for the files its tests write (set 2's file tests hang on a full disk, which leaves no screen dump). Every D81 holds the compiler and its overlays, so an overlay that grows takes room from every set. The sources only set 3 compiles go on set 3's disk alone (`SET3PAS` and `SET3WRITE` in the Makefile), and set 2's disk leaves off the sources only set 1 compiles (`SET1ONLYPAS`): set 2's programs are static, so the runtime growing by a page filled it. Set 6 (`OVLSET`) is the overlay tests again, static, on a disk of their own (`OVLPAS`), since set 2's has no room for them; set 1 runs them dynamic. The record and array assignment tests (`recassign`, `recassignb`, `arrassign`, `arrassignb`; `ASSIGNPAS`) run dynamic in set 5, after `screentest`, and static in set 7 (`ASSIGNSET`), on a disk of their own, since sets 1 and 2 have no room for them either. They are split in four because a program's heap is what's left below `rtLow` (dynamic) or $C000 (static): as two programs they left a few hundred bytes to 2.5K, and the string copies ran it out. `blockstest` and `blockstest2` (the ScreenBlocks library), then `screentest` and `screentest2` (the Screen library), run first in set 5, their sources on that disk alone (with the Net files and `screenblocks.lib`, `NETWRITE`): on set 3's the Screen tests left soundfx's compile no room. Only set 5's disk has `net.hdr` and `screenblocks.hdr` (`HDRWRITE`): with `net.hdr`, set 3's had no room for fivedice's compile. Set 5's disk has none of the other sets' sources (only `done` of `COMMONPAS`): with them it had no room for netspike's compile. `examples/hangman` (a program and three units, `HANGMANSRC`) is compiled only in set 7, whose disk has its sources (`HANGMANWRITE`): its TPUs and objects filled set 3's. It was split into units because, as one file, its compile ran the compiler out of memory (`plans/compilermem.md`). `longline` (120-character lines), then `manyconsts` (with `McUnit`: 300 constants, more than a scope's slots if they took them) and `unitconsts` (with `UcUnit`) run first in set 7, whose disk alone has their sources (`CONSTPAS`). Set 8 (`FONTSET`) runs `fontstest` and `fontsclean` (the Fonts library), then `tmodetest`, `tmodetest2` and `tmodeclean` (the TextMode library), dynamic, on a disk of its own (`FONTWRITE`), with `fonts.lib`, `textmode.lib`, `screenblocks.lib` and their headers (`FONTHDRS`); set 5's disk has them too, for `screendemo`. Set 8 also compiles `examples/chuckaluck` (a program and three units, `CHUCKALUCKSRC`), whose sources are on its disk alone (`CHUCKALUCKWRITE`). The `test` target runs a compile step, then a run step. Any compiler error or warning fails the compile step. Any test failure leaves a `testfailed` file that makes the last program, `done`, print FAIL. When you add a test, add it to `compiletests.s` (in one of the sets, `TESTSETS` and `FIRSTTESTn` in the Makefile) and to `COMMONPAS` or a set's list in the Makefile.

Set 4 (`WORKSETS`) runs some of the others' tests again with a work disk on unit 9 (see "Work disks"): the units, `unitlib`, `libtest`, the file tests, the make tests and `mkcycle` and `mkbad`. `initlib.s` sets `workDevice` to `WORKUNIT`. The system disk (`compilertest4.d81`) has the compiler, overlays, libraries and runtime; the work disk (`compilertest4work.d81`) has the marker, `runtimeN` and the sources (`SYSSRC`, `WORKSRC`), and gets the PRGs, TPUs, objects and the programs' files. `wdsearch` uses WdUnit, whose source is on both disks (the system disk's is `wdunitsys.pas`), and must get the work disk's. The system disk's SHA-256 must be the same after the compile step and after the run step. The run step's PRG is `compilertest4-boot.prg` (`mkboot.py`), a BASIC `RUN "unitobjs",U9`, since a program the emulator starts with `-prg` doesn't have `DEVNUM` 9 and would read `runtimeN` and write `testfailed` on the system disk. Set 4's PRGs differ from the other sets' only in the chain loader's device byte and the next program's name.

A program the compiler must refuse goes in `errorTests` in `compiletests.s` instead, followed by the error number it must report. These are compiled first and never run. The make walk reports some errors (`mkcycle`), a unit's compile some (`mkbad`), the resolver some (`toomanyvars`), the type checker some (`typeerr`: `runCompiler` checks the error after type checking and stops, as the compiler does), and one that code generation passes is linked, since the linker reports some errors. The compile step fails unless each one reports exactly that one error and leaves no object file and no PRG. `toolarge.pas` checks `errCodeSegmentOverflow`, which the linker reports when the program, a 256-byte minimum heap and the runtime stack don't fit below $C000 (static) or `rtLow` (dynamic). A dynamic program gets `errCodeSegmentOverflowDyn` ("Too big; try static") instead, so set 1 expects that and set 2 the other. Either is followed by a line, printed by the linker, saying how many bytes too large the program is.

The Pascal units the tests use aren't listed. `runCompiler` makes them as `compilerasm` does (see "Make"): the first program that uses a unit compiles it on its own to its TPU (unit mode, `compileUnit` in `runcompiler.s`), so every program that uses it is built with it loaded from its TPU. Each disk holds the `tpu` overlay and the TPUs. The PRGs are the same as when the units were parsed from source, so the checksums didn't change. Linking each module from its own object (`plans/objcode.md` Phase 3) changed only the unit-using programs' checksums: a unit's literals and data follow its own code.

The make tests (`makeTests` in `compiletests.s`, sets 1 and 4, run after `compileOnlyTests`) are steps: a DOS command (`MKDOS`, to scratch a file or copy one over another with `C:`) or a compile that must compile exactly the units named, in order (`MKCOMPILE`). `runCompiler` lists the units it compiled in `madeUnits`, and a mismatch prints both lists and fails the compile step. `mkprog` uses MkB and MkC, MkB uses MkA in its interface and MkC uses MkB in its implementation. The harness copies `mka1.pas`, `mka2.pas` (a new implementation) and `mka3.pas` (a new interface) to `mka.pas`, and `mkstale.tpu`, which the Makefile writes (`TP`, TPU version 1, icode version 0), over `mkc.tpu`. A compile step also names the units whose code must be generated (`genUnits`, from `getCodeGenUnits` right after `objCodeGen`): a TPU compiled again from the same source and units has the key its object has, so the stale and missing TPU steps generate nothing, and a step that scratches `mkb.obj` generates MkB alone. The last step rebuilds (`MKREBUILD`: `makeRebuild` makes `runCompiler` call `tpuClean` first) and must compile all three. `mkcycle` is an error test: CycA and CycB use each other. A TPU unit's routine symbols name the interface's declarations, which have no code and no level (no body sets them); `@` of one was read as a constant and given level 0 until `unitrefs` differed (tputest 10).

Set 9 (`MEMSET`) isn't in `TESTSETS`: `make TARGET=mega65 memstats`
compiles its `compileOnlyTests` with `MEMSTATS` and prints the heap's
statistics after each stage of each compile (`plans/compilermem.md`).
`memstats.s` writes each compile's record to a file of its own (`ms00`
on; a file appended to with `,a` was left unclosed) and `memstats.py`
reads them from the D81 and writes `bin/mega65/memstats.txt`. Its
programs are `memnone` (no library), one using each library alone
(`memscreen` and on, measured against `memnone`), the largest examples
and `hangone`, the single-file Hangman, which compiles since phase 3
with about 4K left. A compile that runs out of memory ends the run with
an entry `!` (`memFail`, from `onExit`). It needs
asmlib built with `MEMCHECK=1`.

Every other set checks each compile's memory (`memmargin.s`):
`runCompiler` resets the heap's peaks as a compile (a unit's too) begins
and, after each stage, fails the compile step if the peak span leaves
less than `MEMMARGIN` (8192) bytes of the heap's capacity, printing the
stage and the bytes left. A change that costs the compiler memory is
caught there, not when a large program stops compiling. telnet leaves
the least (about 37K). `make TARGET=mega65 test MEMMARGIN=n` checks
another margin.

A program that only has to compile and link, without an error or warning, goes in `compileOnlyTests`. It isn't run. `examples/fivedice.pas` is there, with the Screen library on the D81, to check the runtime leaves it room.

A program whose object files are checked goes in `objTests` (set 1, after
the make tests). It is compiled through code generation and not linked
(`objOnly` in `runcompiler.s`), must compile and generate the units named
as a make step's (`checkMade`), and is followed by a DOS command, such as
`r0:ovlcall.pob=zztmp` to keep the program's object from the next compile
(MEGA65 DOS needs the `0` in a rename). After the compile step the
Makefile runs `objdumps.py check` on the files in `OBJDUMPS`: it reads
each from the D81 (as `name,s`), dumps the header, symbols, imports and
each call through the runtime's call routines or JSR, without offsets,
and compares the dump with `objdumps/<name>.txt`. `make savesums` saves
them too. Object files are PETSCII: the magic is $CF $C2 and names are
lower case.

`linkTests` (set 1, after `objTests`, in their format) are compiled and
linked. After the compile step the Makefile runs `ovllayout.py` on each
program in `OVLLAYOUTS`: from the program's object (kept by its
`objTests` as `name.pob`) and its units' it works out where every module
must be and checks the PRG, the overlay table and `name.ovl`, relocation
by relocation. The overlay file is a PRG file, so `prgsums.sh` records
its checksum with the program's.

`make TARGET=mega65 load` builds every set's images and copies them to a
real MEGA65 with `mega65_ftp`, as `CTn.D81` (and `CTnW.D81` for a work
disk): the MEGA65 mounts by 8.3 name, and long names that share a prefix
got `~n` aliases, so `compilertest1` once mounted an old
`compilertest.d81`.

After a set's compile step, `prgsums.sh` checks every PRG it compiled against its SHA-256 in `prgsums/setN.txt`, so a change that mustn't change the programs (`plans/objcode.md`) is checked. A new test, or a change meant to change the code, needs new checksums: check the programs, then `make TARGET=mega65 savesums` in `src/apps/compilertestasm` (asmlib built with `MEMCHECK=1`) records them.

## Object file

Code generation writes each module's code to its own object file: the program's, starting with the program header (`prgHeader.s`), to `zztmp`, then each Pascal unit's to `<unit>.obj`, in the imports' order (`genUnits`). For each module it writes the code, then its string literals and data segments, to `zzcode` and keeps its linker tags (`linkerTags.s` in asmlib) in the heap (`startModule`, `finishModule` in `codegen.s`). Then `writeObjFile` (`objFile.s`) writes the object file: a header (with the runtime mode, features and stack size), symbols, imports, the libraries, the frames, the units, a relocation for each tag, then the code copied from `zzcode` (format in `linker.inc`). A unit's object has no libraries, frames or units, and its exports are its symbols: each label with a period it sets (`setLabel`, for `LOC` and data segments). It deletes `zzcode` and frees the tags, so the codegen and linker overlays share nothing through the heap. A tag's location is its offset in the code, and a relocation's target is the offset of the label it names, so local labels need no symbol. A label referenced but never set is an import: the relocation has `LINKADDR_IMPORT` in its kind and the import's number as its target. Codegen keeps each import in the tag tree with `linkTagSet`.

The imports are library slots and linker symbols (`linker.inc`): the runtime's BSS, `heapbottom`, `stacktop`, `heaptop` and `rtinit`. icode lists each library the program or its units use, in the units list's order, with the kinds of its jump table's slots in the icode file's imports table (`icodeImports.s`, `ICODE_IMPORT_*` in `icode.inc`). Code generation keeps the table in a membuf (`imports.s`), calls each library's init (slot 0) and cleanup (slot 1) from it and copies it into the object file. Code generation doesn't use the AST or the units list. dumpicode shows each import as `IMP LIB name slotcount`, then its slots' kinds (`R` or `V`).

A reference to another module's entry is the label `name.N`: the module's name and the entry's number in decimal (`icodeExports.s`). A library's slots and a unit's entries are numbered alike: 0 the init, 1 the cleanup, then from 2 each interface routine and variable in order. icode names library calls and variables (`SSP`), a unit's init block (`UIC`), its interface routines (calls, `@`, their `LOC`) and its interface record and array variables' blocks (`DAT`, `DIR`, `DIA`, `DCC`, `DCF`, `SAL`) that way, through `icodeFormatDeclLabel`. A unit routine's symbol names its body's declaration, so an entry is matched through its interface declaration's symbol (`decl::node`). Code generation names the init and cleanup calls, and the linker defines `name.N` at each library slot; a unit's entries are its object's exports. No other label has a period: a block's field and element labels add `+` and an offset. A library's record and array variables are the program's, built by its startup, so their blocks keep their own labels (`icodeFormatBlockLabel`). dumpicode masks labels as `xxxxx` but shows an entry in full. icodetest 35, 39 and 43 and compilertestasm's `unitrefs` (set 1's first program) check this.

Every other label is local to its icode file, and is made from a heap address, so it is unique only in one compile. Each module has its own object file and tag tree, so a unit compiled on its own can use the same labels as the program. (Before each module had its own object, a unit's labels got a scope byte in front.)

The linker (`genObjCode.s`) decides every address (`rtlayout.inc`). It reads each module's object file (`readModule`), the program's first, then the units its object lists: the header (`errObjFileInvalid`), the exports, the imports (`imports.s`), the program's libraries, frames and units, and the relocations, sorted by offset (`sortLinkerTags.s`). An import gets a number for the whole link the first time a module names it, and each module keeps a map from its own numbers (`mapImport`). The frames and the exports are defined once the modules are placed (`deferSymbol`, `defineDeferred`). It lays out the BASIC line, the runtime (`runtime.s`), each library (`loadLibrary.s`, which defines a symbol at each slot), the modules (`layoutModules`) and the runtime's BSS (`runtimeBss.s`). An import nothing defines is `errUndefinedLabel`, with its name printed after it, and a missing or bad library is `errLibraryFileInvalid`. Then it checks the size (`checkCodeSize`) and writes the PRG, patching each relocation as it copies each module's code (`writeModule`, which opens the module's file again and skips to its code). The program's object file is deleted after every link, and an error leaves no PRG. A unit's stays beside its TPU: code generation skips a unit whose object is current (`objcache.s`): it holds the key of the TPU it was made from (`OBJ_FLAG_CACHED`: the TPU's source CRC and a CRC of its header and used units, which change with everything the unit's icode depends on), and has this object format and `RT_ABI_VERSION`. A unit compiled from its own icode file (no TPU) gets no key and is made each time. `getCodeGenUnits` names the units code generation made. compilertestasm's `unitobjs` (set 1's first program) has a unit two others use.

### Adding a test program

Name its failure maker `testfailed`, call `ReportFailure` and make sure the program doesn't use that filename itself.
Its name is at most 11 characters: `sourceFn` in `compiletests.s` holds
the name, `.pas` and a null in 16 bytes (a longer one overran it and hung
the compile step).

### Makefile hazard

`make test` needs WSL, and the build tools (`make`, `c1541`, `petcat`) are only available there. It also needs `XMEGA65=xmega65.exe` set so WSL runs the Windows emulator.

### Orphaned emulators

`timeout` in `runtest.sh` kills the WSL wrapper, not the Windows `xmega65.exe`. A timed-out run leaves an emulator running that locks its D81 image, and the next run then fails with "Permission Denied" until the process is killed.

`-prgexit` doesn't always see a program return: one whose output fills
the screen can sit at `READY.` until the timeout, which looks like a
hang and leaves no screen dump. To see such a screen, run the emulator
from Windows with `-uartmon :4510` (it exits with a WSL shell started in
the background) and read the 80-column screen at $0800 with the
monitor's `M` command over TCP.

## Language and compiler quirks

### Comments

Use `//` comments in Pascal tests. The compiler does not support `{ }` comments. If used, the compiler will hang.

### Unary minus

A minus before a number literal sets the literal's `expr::neg`, which the
typecheck uses to type and range check it. A minus before anything else
makes an `EXPR_NEGATE` with the operand in `left` (`parseFactor`). The
typecheck keeps a signed integer's or real's type and makes Byte Integer,
and Word and Cardinal LongInt (`evalNegate`). icode converts the operand to
that type (`IC_CVI`) and negates it (`IC_NEG`), and codegen calls
`RT_NEGATE`.

### Constant expressions

A positive literal under 128 is a ShortInt, so `4 * 12` is typed Integer.
The precision warnings (`checkIntegerPrecisionWarning`) and the mixed-sign
comparison warning (`checkConstOperand`) first ask `evalConstInt` for the
value of an expression of integer literals, constants, unary minus, `+`,
`-` and `*`, and warn only if the value doesn't fit. Anything else (Div,
a variable, a step past 32 bits) is checked by its type as before. The
value is only for warnings: the expression isn't folded or marked
`TYPE_FLAG_ISCONST`.

A binary operation between a constant and a variable takes the
variable's type, widened if the constant is wider
(`getBinaryExpressionType`, rule 3). A named constant's width is its
type's: `setLiteralSize` once knew only literal nodes, so with `Big =
$FF80000`, `Big + w` (w a Word) was a Word and lost its upper bytes
(icodetest 50, typechecktest 22).

### Constants' types

Every constant of one kind shares one type (`getConstType`,
`src/shared/hdr/consttype.s`; `plans/compilermem.md` phase 4). The parser
gives it to each constant (`parseConstant`), and the header loader
(`shareConstType` in `hdrload.s`) puts it in place of a constant's type
record, so a `.hdr` or TPU written before still loads. The types, one for
each kind a constant can have (`CONST_TYPE_COUNT` in `error.inc`), are in
the block `initCompilerErrors` allocates, after the messages
(`CONST_TYPE_SLOTS`), which is never freed and which `clearMemHeap` keeps.
asmlib's `parserErrors` points to it, in its jump table segment
(`ASMBASE + 296`) so the overlays and apps can read it. `freeDecl` never
frees a `DECL_CONST`'s type. A shared type never changes: it has the size
`getTypeSize` gives its kind, which `resolveDeclaration` writes again, so
the `.hdr` and TPU records, which hold the size, don't depend on what was
compiled before. A type with `TYPE_FLAG_ISCONST` of another kind (a
subrange limit's, an enumeration value's) belongs to its owner. The parser
overlay links `consttype.s` too, which parsertest's coverage doesn't
instrument. tputest checks this (see "TPU Tests").

### Subranges

A subrange's limits must both be integers, both characters or both values
of one enumeration. A limit can be a constant, so the resolver checks them
(`resolveSubranges`), not the parser. It gives an integer subrange the
narrowest of Byte, Word or Cardinal (low limit not negative) or ShortInt,
Integer or LongInt that holds both limits, and a character one Char. An
enumeration subrange keeps the parser's subtype, a declared type named
after its low limit (see `getBaseType`). It runs before the declaration's
symbol copies the type.

### String comparisons

`=`, `<>`, `<`, `<=`, `>` and `>=` compare strings
(`plans/stringopers.md`). The type checker's `checkStringOperands`
(`checkRelOpOperands.s`), after `getBaseType`, classifies each side with
`getStringKind`: a Char (a Char subrange too), a string (a String, a
literal, a string object, or an array whose element's base type is Char)
or neither. Two Chars, or two of neither, go on to the other checks, so
Char with Char stays an ordinal comparison. A string with a string or a
Char is Boolean, and a string operand against anything else is one
`errIncompatibleTypes`.

icode gives each operand's kind as `icodeExprRead` returns it, except a
string object (a String function's result, `readOperand` in
`icodeCompExpr.s`), and `exprSubscript` returns `TYPE_CHARACTER` for
`s[i]` (it returned `SSR`'s opcode, $0A, a literal's kind). `EQU` to `GTE`
carry string kinds as they carry numeric ones; codegen didn't change.

`comp` (`comp.s` in the runtime) sends a comparison to `compString` if
either kind is a literal, a String, a string object or an array.
`strOperand` makes each operand a pointer to its first character and a
length: a String after its length byte, a literal up to its zero, an array
after its 6-byte header (`arrayLength`, `arraylength.s`), a Char its own
value's byte. `strCompareN` (`strcompare.s`; `strCompare` falls into it)
compares them unsigned, in PETSCII order, and `freeObj` frees each
`TYPE_STRING_OBJ` operand before the Boolean is pushed. Its variables,
`cmpVals` and `cmpKinds`, are in `irqcall.s`'s block with `compOper`.
This raised `RT_ABI_VERSION` to 4. compilertestasm's `strcomp` (sets 1
and 2) and `strleak` test it.

`arrayLength` gives an array of Char's length as `convertString`
(`strconvert.s`) does: an empty dynamic array (0..-1) is 0, and 256 or
more is `rteStringOverflow`. It once wrapped 256 to 0. `dynarraya` and
`strovf` (run by `rtdyntest.sh`) check this.

### Record and array assignment

`a := b` of a whole record or array is a deep copy
(`plans/structassign.md`). The type checker's `checkStructAssign`
(`checkStructAssign.s`) requires the same type (`isSameType`: a record by
its field list, `paramFields`; arrays both static or both dynamic, with
the same element type and, if static, bounds), no file inside
(`typeHasFile`) and one side whose path starts at a variable or parameter
(`pathHasRoot`, else `errPointerCopy`). A function can't return a record
or array (`errArrayReturnType`); `errArrayAssignment` is no longer
reported. icode's `structAssign` pushes the source, then the target (a
dynamic array's slot, else its data's address), and writes `DCA` with the
declaration block `declBlockLabel` (`icodeDeclLabel.s`) names from either
side's path. Every record and array parameter has a block (`paramDecls`).
Codegen calls `RT_ASSIGNDECL` (`assignDecl` in `decl.s`), which frees the
target's members and clones the source into it in place, or for a dynamic
array frees the block and stores a new clone in the slot; a target that is
the source does nothing. icodetest 49, runtimetest's `decl` suite and
compilertestasm's `recassign`, `recassignb`, `arrassign` and `arrassignb`
check this.

### Source line length

The compiler and the editor take lines of up to 120 characters,
comments included (`MAX_LINE_LENGTH` in `linelen.inc`, which
`tokenizer.inc`, `buffer.inc` and `editor.inc` include;
`plans/editor120.md`). The editor scrolls a line longer than the screen
sideways (see "Editor Tests") and cuts a longer line in a file it opens to
120 (`addChar` in `fileread.s`), so saving it loses the rest. Keep test
sources to 80 unless they test long lines. A longer line is
`errSourceLineTooLong`
on its own line (`getLine` in the tokenizer's `buffer.s`), and the
characters past 120 are dropped. An identifier longer than 23 characters
(`MAX_IDENT_LENGTH`, `decl::name` less its zero) is `errIdentifierTooLong`
and is cut to 23 (`checkIdentLength` in `tokenizer.s`); `declCreate`,
`paramListCreate` and `unitCreate` never copy more than their name
fields hold. tokenizertest 6 and 7, parsertest 26 and error tests 113 and
114, and compilertestasm's `longline` (set 7) check this.

## Environment

### WSL

The build and test environment is run entirely inside WSL. All the tools needed for building and
testing are in the WSL path.

`c1541`, `petcat`, `ca65`, `ld65` and `xmega65.exe` are Windows executables that WSL runs through
interop. They get the current directory, but they can't open a `/mnt/c/...` path. Give them
relative paths (`cd` first), as the Makefiles and `runtest.sh` do. `make`, `sed`, `dos2unix` and
`python3` are Linux programs.

Run WSL commands through a login shell: `wsl bash -lc "make TARGET=mega65"`. Without `-l`, `ca65`
isn't on the PATH and make fails with "ca65: No such file or directory".

From Git Bash, a `/mnt/c/...` argument to `wsl` is rewritten into a Windows path, and `$` inside
`wsl bash -lc "..."` is expanded by Git Bash before WSL sees it. Set `MSYS_NO_PATHCONV=1`, or put
the commands in a script file and run that.

`c1541` stops at the first command that fails, such as a `-write` of a file it can't open, and
skips the rest without saying so. List the disk's directory afterwards to check.

### Python

Python 3 is installed in WSL only (`python3`), which is where the Makefiles run it. On Windows, `python3` is only the Microsoft Store stub.

### Line endings

The `.pas` and `.s` sources use CRLF in the working tree. In Git Bash, `sed -i` strips the CRs, so check afterwards with `file`.

### Git

The repo's autocrlf setting means `git diff` shows LF, so don't read those as a line-ending problem.

## Runtime modes

A compiled program gets the runtime (`src/lib/runtime`) one of two ways,
chosen by the `(* $StaticRuntime *)` and `(* $DynamicRuntime *)` directives
(`RT_MODE_*` in `asm.inc`). Both are allowed only in a program
(`errDirectiveProgramOnly`) and not together (`errConflictingDirectives`).
The parser keeps `runtimeMode` and the compiler apps pass it from
`getParserRuntimeMode` to `setIcodeRuntimeMode`, with the stack size
(`setIcodeStackSize`). The icode file's header carries both to code
generation (`readIcodeHeader` in codegenasm). The header is the file's
first bytes, before the instructions (`ICODE_*` in `icode.inc`). It holds
the format version, the kind (program or unit), the mode, the stack size
and the module's name. dumpicode prints it as the dump's first line,
`HDR PRG name mode stacksize`. A header code generation can't read is
`errIcodeFileInvalid`.

- **Dynamic, the default.** The PRG has an empty jump table at `RT_BASE` and
  the loader (`loader.s` in linkerasm) after it. The header calls the
  loader in place of `RT_RUNTIMEERRORINIT`. It loads `runtimeN` at `rtLow`
  (from the file's header, `RTH_*` in `asm.inc`), copies the jump table,
  patches the header's stack and heap tops and jumps to
  `RT_RUNTIMEERRORINIT`. A missing or bad runtime, or a program that doesn't
  fit below `rtLow`, prints a message and returns to BASIC. The linker
  reads `runtimeN`'s header at link time for `rtLow`, which `checkCodeSize`
  uses as the ceiling, and patches the header's address into the loader's
  first two instructions.
- **Static.** The linker (`runtime.s`) reads the core's jump table, patches
  it from each needed package's header, writes it and copies the rest of
  the core and the packages straight into the PRG.

The mode, the features and the stack size travel in the object file's
header, so the linker needs no entry point of its own for them.

`runtimeErrorInit` clears the runtime's BSS in both modes, so a program run
again from memory finds it zeroed.

## Runtime packages

The runtime linked into compiled programs (`src/lib/runtime`) is split into a
core and three packages: dynamic arrays (`dynarray.s`), files (`fileops.s`,
the file-only half of file I/O) and trig (`trig.s`). `src/asminc/rtpkg.inc`
describes the layout. The core never calls a package except through the jump
table. Its entries for a package point at a stub (`rterror.s`) that raises
`rtePackageNotLinked` and prints the package number.

`mkruntime.py` links every package combination and writes these files to
`bin/mega65`. N is `RT_ABI_VERSION` in `asm.inc`:

|File                |Contents                                       |
|--------------------|-----------------------------------------------|
|`coreN`             |Its length, then the jump table, core and BSS  |
|`dynarraysNa`       |Dynamic arrays, after the core                 |
|`filesNa`, `filesNb`|Files, after the core or after dynamic arrays  |
|`trigNa` to `trigNd`|Trig, after the core plus each subset of others|
|`runtimeN`          |Every package, at `rtLow` up to $BFFF (dynamic)|

`runtimeN` is linked twice: once for its size, then at the highest page it
fits below $C000.

A variant's letter is `a` plus the `RTF_*` bits of the packages before it.
Each variant starts with a header listing the jump table entries to patch.
The link fails if the core imports from a package, a package imports from
another package, or the core differs between links. A package's variables
are reserved in the core (`pkgbss.s`), so they don't move.

The icode overlay records the features a program uses in `runtimeFeatures`
(`RTF_*` in `asm.inc`): a file variable, record field or array element
(not a parameter), a `SetLength` call, or a library call to `Sin`, `Cos` or
`Tan`. They are known only once the code is written, so the file's last
instruction, `EOM`, carries them to code generation, which writes them to
the object file. In static mode the linker (`runtime.s`)
patches the jump table for each needed package and copies the core, then
the variant of each. Dynamic mode ignores the features. `make ALLPKGS=1` in
`src/overlays/codegenasm` links every package into every program, for
debugging.

`src/lib/runtime/rtfiles.mk` lists the runtime files. Every disk image the
compiler runs from must have them (`RTWRITE`), and dynamic programs need
`runtimeN` on the disk they run from.

Code generation keeps the code it writes short by calling the runtime for
anything it would repeat (`callframe.s`). Most of these routines take
their operands from the bytes after the `JSR` (`fetchInline1` to `3`
read them and move the return address past them on the CPU stack), so
the generated code is the `JSR` and the bytes: reading a variable or its
address (with a short form for a global), an assignment, a
comparison, `+` and `-`, a conversion, a constant, a branch and a call.

Code generation holds a comparison back (`pendingComp` in
`processIcodeInstructions.s`, set by `genComp`) and writes it with what
follows (`plans/codesize.md` phase 2). A `BIF` or `BIT` merges it into
one call, `compBranchFalse` or `compBranchTrue`: `compInline`'s three
bytes, then the target. An `And` or `Or` sets `RT_COMP_AND` or
`RT_COMP_OR` in its comparison byte, and the runtime (`compLogic` in
`callframe.s`) And's or Or's the result with the Boolean under the
operands; such a comparison can still merge into a branch. Any other
instruction, and the end of the file, writes it as `compInline`
(`flushComp`). This raised `RT_ABI_VERSION` to 5.

Phase 3 holds three more things back, each written by the next
instruction unless it takes it (`flushHeld`). The address of a variable
at level 1 or 2 (`vdwOper`, `pendingAddr` in `pshOper.s`) merges into a
`SET` right after: `assignGlobal` or `assignVar2` (offset, the
variable's type, the value's type) or `assignStrGlobal` or
`assignStrVar2` (offset, the value's type); a global's offset has the
frame relocation `pushGlobalAddr`'s has. Byte literal pushes
(`byteOper`, `heldBytes`, up to two) become loads of the width and
precision when an `OUT` follows (`outOper`, `popWidth`), and otherwise
`pushZero`, `pushOne` or `pushByteInline`. A `JSR` to `pushEax` is held
by `genThreeAddr` (`pendingPush` in `codegen.s`, only while
`processIcodeInstructions` runs) and dropped with a `popEax` right after
it; any other byte written, and any instruction but `CCT`, `NEG` and
`NOT` (whose code starts with `popEax`), writes it first, since a label
or relocation reads `codeOffset`. Level 2 reads and addresses have
their own forms, `pushVarInline2` (offset, type) and `pushVarAddr2`
(offset).

A call is `PUF`: `pushFrameCall` (or `pushFrameCall2` for a routine at
level 2) pushes the frame with no return address; then the arguments;
then `ASF` and `JSR` together: `callRoutine` (or `callLibRoutine`, and
the level 2 forms) takes the level and the routine's address from the
bytes after its `JSR`, activates the frame and stores the address past
them as the frame's return address; then the parameters' `POP`s and
`POF` together: `popFrameN` takes the number of parameters (plus $80 for
a function). Code generation holds `ASF` and the `POP`s back for this
(`pendingAsf`, `pendingPops` in `processIcodeInstructions.s`); any other
instruction writes the held `POP`s first. A call through a routine
pointer (`PPF`, `JRP`) still uses `pushFrame` with the return address.

Phase 4 folds `popFrameN` into the call (`plans/codesize.md`, "Phase 4
design"). Code generation holds the `JSR` too (`pendingCall`,
`callLevel`), with its address's relocation already recorded; `LOC` and
`POP` keep it held, and `POF` writes `callRoutineN`, `callRoutine2N` or
`callLibRoutine2N` with `popFrameN`'s byte plus `RT_CALL_POPS` ($40)
after the address. Any other instruction (a String argument's `DEL`), 64
parameters or more, or a library routine at another level writes the
old form and `popFrameN` (`flushCall`). The call keeps the count byte in
the third byte of the frame's return address slot (`stackP - 8`), which
a frame made any other way has 0 in. `returnFromRoutine` (`rtstack.s`),
where a Pascal routine ends and where `callLibRoutine2N` makes a library
routine's `RTS` go, sends a nonzero byte to `popReturn` (`callframe.s`),
which pops the parameters and frame and returns past the call's bytes.
Overlay calls, thunks, library callbacks and routine pointers make
frames the old way and keep the old forms.

A new jump table entry grows `RT_JMPTBL_SIZE` and needs a new
`RT_ABI_VERSION` once the old one has been released.

A runtime error doesn't stop a chain: `exit` runs the program's cleanup,
which chains to the next PRG. So `runtimeError` (`rterror.s`) records the
error at `RTERR_RECORD` (`asm.inc`, $1EFA: "ER" and the code), and `done`
fails if it finds one, prints the code and clears it; the compile step
clears it first. Before this, a test that crashed before writing
`testfailed` passed (dynarraya's `'x' + chars` overflowed unnoticed). A
test without a file variable can't write `testfailed`, so the `rtpkg*`
tests fail with a runtime error (division by zero) instead.

### Runtime tests

The `rtpkg*` tests, `soundfx` and `examples/fivedice.pas` say
`$StaticRuntime`. Set 2
of `compilertestasm` builds every program static (`FORCESTATIC`, from
`STATICSETS` in its Makefile); sets 1 and 3 are dynamic. `rtdyn` runs with
the dynamic runtime. After set 3 compiles, `rtdyntest.sh` checks that
`rtdyna` and `rtdynb` (with and without `$DynamicRuntime`) are the same PRG
and runs `rtdynb` with a missing, a bad and a too-low `runtimeN`. It also
runs `rterrexit`, which ends with a runtime error: `exit` (runtime) puts the
KERNAL's IRQ handler back and jumps to the program's exit handler, the
start of the libraries' cleanup, so the program must print the error and
return to BASIC. The chained tests can't check that, since there the
cleanup chains to the next program.

A function's String result is a string object (the type checker sets
`evalTypeKind` of a call returning String to `TYPE_STRING_OBJ`), so the
assignment, the parameter copy (`SCV`) or the concatenation that uses it
frees it. `strleak` calls such functions thousands of times and runs out
of memory if one leaks.

The runtime's heap (`memheap.s`, not asmlib's) is a best fit over a MAT
whose entries are in address order with contiguous blocks. `heapFree`
merges a freed block with the free blocks on either side
(`mergeFreeBlock`; a merged size stays below $8000, the allocated bit)
and trims free entries from the end. `heapAlloc` splits a reused block
that is larger than the request (`splitEntry`), leaving the rest free in
a new entry after it, unless the MAT has no room for one. Without the
split a small request took a whole merged block, and `s := UpCase(s)`
grew `s` by its length each time (the value parameter's copy merged with
`s`). Without the merge, a string built a character at a time
left two holes per step, each too small for the next, and a dynamic
program's 8K heap ran out (`strcomp`'s 255-character strings). `strleak`
builds such strings in both orders.

A file in an array or record is freed with it (`freeFileHandle` in
`record.s`), as `fileFree` frees a file variable: its name is freed and,
if it is open, it is closed. A handle cloned with its array or record is
left alone. A routine's local records are freed through their declaration
blocks (`DCF` with `LOCALVARS_RECORD`), as its arrays are, so their
strings, files and arrays are freed too. They were once `DEL`ed, which
freed the block alone (issue 17). `filetestb`'s `TestFreeFileHandles`
checks this: names that aren't freed run the heap out of memory, and a
file left open is closed when it is freed, so its line can be read back.

`trimFreeBlocks` trims the first entry too, so a heap whose blocks are
all free is empty. A new block goes after the last entry's block, free or
not, and `checkFreeSpace` measures from there, in 17 bits: it once
measured from the last allocated block, so a block after a free first
entry was given memory in the MAT, and added in 16 bits, so a large
request near $FFFF wrapped and fit. A request of $8000 or more is out of
memory: the sizes are compared as signed numbers, and such a request fit
any free block. runtimetest's heap suite checks these (tests 29 to 32).

A string's block is its length plus 1, so a 255-character string's is
256: a routine that makes one passes the size in A/X with the carry of
that add in X. Computed in A alone it was 0, the heap put the next block
on top of it, and `strcomp` failed on the MEGA65 and passed in the
emulator by the luck of its layout. `strroutines` (`TestLong`) makes a
255-character string with each routine that makes one and checks it after
the next allocations.

The header switches the BASIC ROM out of $A000-$BFFF. A large program's
cleanup is under it, so the cleanup switches it back in from a stub it
writes at $1600 (`prgCleanup.s`). `soundfx` is static and large enough
that its cleanup and chain code are under the ROM.

### Library callbacks

A library that runs a Pascal routine from an interrupt (System's raster
callback, Sprites' collision callback, Sound's done callback) brackets
the call with `rtIrqCallBegin` and `rtIrqCallEnd` (`irqcall.s` in the
runtime). They save the runtime's zero page and the runtime variables an
expression uses for a moment, which `irqcall.s` holds in one block (a new
one of those goes there), and the inputs of the hardware multiplier and
divider ($D770-$D777), move `sp` down, and set `stackP` and
`currentNestingLevel` to the program's frame (kept by `rtStackInit`) and
level 1: the interrupted code may be between setting one and the other.
After `rtLibCallRoutine` the library pops the parameters and calls
`rtLibStackCleanup`, which pulls the byte `rtLibCallRoutine` leaves on
the CPU stack. compilertestasm's `irqcb` and `soundseq` test this.

Don't write `$Word` in a `(* *)` comment of a Pascal test: the tokenizer
reads it as a directive.

## Themes

The editor's syntax highlighting colors come from the themes overlay
(`src/overlays/themes`). A theme (`THEME` in `editor.inc`) is a 16-byte
PETSCII name, space-filled, and `THEME_COLORS` (11) colors of 4 bytes:
palette index 0-31, then R, G, B 0-15, in `SYNTAXHL_*` order (number,
keyword, string, comment, operator, identifier, cursor, UI, background,
error, warning). `loadDefaultTheme` fills a `THEME_BUFSIZE` buffer
indexed by `SYNTAXHL_*` (byte 0 unused) with VIC color numbers. A new
color is appended to `SYNTAXHL_*`, so no index moves.

### Theme file

`themes.dat` is the user's file and `themes.def` the defaults (F8 in the
theme screen). Version 1:

|Offset|Contents                                         |
|------|-------------------------------------------------|
|0     |`THEME_MARKER` ($FF)                             |
|1     |`THEME_VERSION` (1)                              |
|2     |The selected theme number                        |
|3     |`THEME_SIZE` (60) bytes per theme, until EOF     |

Version 0 has no marker or version: the selected number, then 52-byte
themes with the first nine colors. The reader converts it, filling in
error and warning with a copy of the theme's UI color, and the next save
(F1) writes version 1. Any other version, a file with no whole theme or a
missing file is unreadable: `themes.dat` falls back to `themes.def`, and
that to the built-in theme (`builtinTheme` in `themefile.s`). A partial
last theme is dropped, and a selected number past the end becomes 0.

Every color carries the RGB of its palette slot, so two colors on one
slot with different RGB clash (the last written wins). The theme screen
keeps a slot's colors in step when it edits one (`copyColorToTheme`) and
moves error and warning off the background's slot when the background
changes (`adjustHighlightColors`).

### Theme generator

`src/shared/mkthemes.py` writes a theme file from `src/shared/themes.txt`
(the 12 shipped themes, by name and color). The root `Makefile` builds
`bin/$(TARGET)/themes.def` from it and writes it to the D81 as both
`themes.dat` and `themes.def`. A color line is a name and an index with
R G B, an index alone (the MEGA65 default RGB) or another color's name
(a copy, as `error ui`). It warns about palette slot clashes and stops on
range, name and missing or duplicate color errors, naming the line.
`--format 0` writes version 0; `--version`, `--selected` and `--truncate`
make bad files for the tests. Theme names are ASCII; extend the PETSCII
conversion if a name needs characters it lacks.

`make mkthemes-test` (run first by `make test`) runs
`src/shared/test_mkthemes.py`: `themes.txt` against the SHA-256 of the
old blob in format 0 and the blob plus the copied colors in format 1,
the bytes of `mkthemes-tests/good.txt`, and the bad inputs in
`mkthemes-tests`, each of which names its expected line and message on
its first line.

## Work disks

`plans/workdisks.md` describes the system disk (the distribution, read
only) and the work disk (the user's files). asmlib keeps `sysDevice` and
`workDevice`; single-disk mode is the two equal. The `workdisk` overlay
(`src/overlays/workdisk`, `workdisk.inc`) has `wdCheck` (is a unit a work
disk, blank, or neither), `wdCreate` (fill a blank disk: `runtimeN`, the
system disk's `themes.dat` if it has one, then the marker `p65work`, and
scratch them if one fails) and `wdRefresh` (copy `runtimeN` to the work
disk if no file of that name is there). Each returns a `WD_*` code. No
DOS command copies between units, so `copyFile` reads a block from one
and writes it to the other. The overlay opens its own command channels
(logical files 14 and 15) before a unit's files and closes them after,
since a command channel's close closes the unit's files, and clears
`STATUS` before each read, so an earlier file's EOF isn't taken for this
one's.
It never writes to `sysDevice`: `wdCheck` refuses it (`WD_SYSDISK`).

At a cold start (no chain hand-off, `handedOff` clear) the editor's
`main` calls `wdStartup`, which sets `workDevice` without asking when it
can: it checks units 9 to 11 (`WD_FIRST_PROBE` to `WD_LAST_PROBE`, not
`sysDevice`) and uses the one work disk it finds, refreshed, or
single-disk mode if nothing answers. Otherwise, or if the refresh fails,
it shows `wdDialog`, the startup dialog: single-disk mode, a work disk
(checked and refreshed) or a blank disk made one. W in the IDE's file
screen or directory screen shows the dialog too (`editorHandleWorkDisk`, then
`EDITOR_LOOP_WORKDISK` in the editor app's loop): it saves the files with
names, asks before dropping other changes and closes every file first,
since they are the old disk's. (A key held at startup can't ask for the
dialog: BASIC's RUN and DLOAD don't take Return with a modifier held.)
The dialog sets the KERNAL's 80 by 25 screen and prints with `CHROUT` in
40 columns. In the IDE, the directory screen's D
lists the system disk (`dirDevice`); a file opened from it is read-only,
and R and S do nothing there. The status bar shows `Work` or `System`.
Building such a file (F5, F7, F8) first writes it to the work disk and
makes the buffer that file (`copyToWorkDisk`); Save As does the same under
the new name. The help file is never built.

The command-line compiler (`compilerasm`) runs in single-disk mode unless
the source name, typed or in `autosrc`, starts with a unit and a colon
(`9:name`, `getSourceFn` in `sourcefn.s`). It then loads the overlay and
calls `wdUse`: the system disk's unit is single-disk mode, any other must
be 8 to 30 and a work disk (`wdCheck`, then `wdRefresh`), or it prints the
dialog's message for the code and the compiler stops. `make TARGET=mega65
test` in `src/apps/compilerasm` (`prefixtest.sh`) runs the compiler
headless with a unit 9 disk. A successful command-line compile doesn't
return to READY as `-prgexit` sees it, so the emulator would run to the
timeout and be orphaned; each case's source has a parse error instead.

## Library object files

`loadLibrary.s` (linkerasm) reads two formats
(`docs/docs/libraries/objfile.md`). v1 is the ld65 PRG, relocated by
treating any byte in the library's own pages as an address's high byte.
v2 (load address $0000) carries a table of the addresses, written by
`src/lib/mkreloc.py`, which links twice and fails on `#<label` or
`#>label`. Its BSS isn't in the file; the loader writes zeros for it.
`demolib2` (demolib's `src2`, tested by compilertestasm's `libtest2`)
is the v2 twin of demolib.

## Screen library

`src/lib/screen` is being grown in phases (`plans/screenlib.md`). It is
a v2 library. No routine knows a mode by name: `syncLayout` (`layout.s`)
reads `SCRNPTR`, `COLPTR`, `LINESTEP`, `CHRCOUNT` and `DISPROWS`, and
`cellAddr` turns a 0-based column and row into 32-bit screen and colour
RAM addresses in ptr1 and ptr3 with the hardware multiplier. Every
drawing routine calls `syncLayout` first and clips to the KERNAL
editor's window, which `syncLayout` reads (`$E4`-`$E7`) and cuts to the
screen (`clipLeft` to `clipBottom`): nothing outside it is written.
`GetChar`, `GetCharRaw` and `GetColor` (`read.s`) read anywhere on the
screen, and a cell off it reads as 0. The
cursor and window routines are the editor's (`PLOT`, `ESC` codes), with
rows and columns 1-based on the whole screen. The editor flashes the
cursor from its interrupt while `$1120` is 0 and puts the cell under it
back later, but `CHROUT` and `PLOT` never take it off first, so
`CursorOn` hooks `CHROUT`'s vector (`$0326`) to take it off around each
character, and the library's own writes and moves call `hideCursor` and `showCursor` (`cursor.s`, which
nest). Cleanup unhooks it. A Q load (`neg neg lda`) sets X, Y and Z too, so a
routine that stores through `(zp),z` after one must set Z again.
A colour RAM byte's low nibble is the colour and its high nibble the
VIC-III's attributes (blink, reverse, bold, underline), which the KERNAL
keeps on. Colours 16-31 are 0-15 with bold, as `SetTextColor` takes and
`GetColor` gives them. `SetAttributes` (`setcolor.s`) keeps all four
(`AttrBlink` to `AttrUnderline`) in `attrs`, which the drawing routines add to the text colour; clearing and
`Write` don't. `WaitVBlank` and `WaitRaster` (`timing.s`) sample the
VIC-II raster, since an interrupt can stop the CPU while the line passes.
compilertestasm's `screentest` and `screentest2` (set 5; one program
ran the compiler out of memory) check what the routines write, and set 5
compiles `examples/screendemo.pas`.
In Pascal, upper case letters in a string are PETSCII $C1-$DA after
petcat, screen codes $41-$5A; lower case ones are screen codes 1-26.

## ScreenBlocks library

`src/lib/screenblocks` (`plans/screenlib.md` phase 5) fills, colours,
scrolls, boxes, saves and restores rectangles, a v2 library of its own so
a program that only draws text doesn't carry it. A library can't call
another, so it assembles Screen's `layout.s` and `util.s` from
`../screen/src` (a change there changes both) and takes the cursor off
from the editor's variables (`cursor.s`), not Screen's. Each routine
clips the rectangle (`clipRect` in `rect.s`; `SaveRect` to the screen,
the rest to the window) and runs one DMA job a row (`dma.s`: enhanced,
F018B, both megabytes as options); scrolling right and `ColorRect`,
which keeps blink, reverse and underline, use the CPU. Labels mustn't
be 4510 mnemonics (`ROW` is one). compilertestasm's `blockstest` and
`blockstest2` (set 5) check it, and `screendemo` uses it.

## Fonts library

`src/lib/fonts` (`plans/screenlib.md` phase 6), a v2 library, sets and
reads the VIC-IV's charset pointer (`CHARPTR`, `$D068`-`$D06A`), selects
the ROM fonts (A `$29000`, B `$3D000`, C `$2D000`, keeping bit 11, the
case Screen's `SetLowerCase` sets) and copies one (DMA), defines a
character or loads a file into the charset in use. It writes only to RAM
(`charRoom` in `charset.s`): not below `$2000`, the ROM or past `$5FFFF`,
at most 4096 bytes and never past `$1F6FF` in bank 1, so `FontArea2`
($1EF00) takes 2048. `LoadCharset` reads with `CHRIN` on logical file
12. Cleanup puts back the pointer init saved if the library changed it.
`DefineChar`'s bitmap is the data's address, so an element of an array
of `CharBitmap` or a record's field works (`plans/libvarstruct.md`).
compilertestasm's `fontstest` and `fontsclean` (set 8)
check it, and `screendemo` uses it.

## TextMode library

`src/lib/textmode` (`plans/screenlib.md` phase 7), a v2 library, shows
text sizes of the program's own, scales and fine scrolls the text and
flips between two pages. It writes the VIC-IV's layout registers
(`textmode.inc`). `SetTextSize` writes `$D031` (H640, and V400 past 25
rows), which is hot, keeps `CHARPTR` over it and then sets `CHRCOUNT`,
`LINESTEP`, `DISPROWS` and `CHRXSCL` (1.5 times the columns, so they fill
640 pixels: `CHRXSCL` is in 120ths of a character pixel per pixel, which
phase 7's probes found), and puts page 0 at `$40800` (colour offset
`$4000`), so the KERNAL's screen at `$0800` is never written. It sets the
editor's window (`$E4`-`$E7`) to the whole size, so Screen clips to it.
Page 1 is `$12000` (colour `$2000`), in the block Graphics will share
(the shared library area's owner byte), cleared when taken and once per
size. `SetCharScale` divides `CHRXSCL` and multiplies `CHRYSCL`, which
the emulator ignores. `SetFineScroll` adds to `TEXTXPOS`/`TEXTYPOS`,
keeping `SPRTILEN`. Init saves the registers and the editor's window and
cursor; cleanup puts them back (`$D031` first) without clearing, so a
runtime error's message, printed before cleanup, is still on the
KERNAL's screen. The editor writes at `SCRNPTR`'s low 16 bits, so
anything printed while page 1 is shown lands at `$2000`, in the program:
the docs say never to print then.

The draw page is in the shared library area (`src/asminc/libshared.inc`,
`$1D00`-`$1DFF`, `docs/docs/libraries/shared.md`): while `LS_TM_FLAGS`
has `LS_TM_DRAWPAGE`, Screen's `syncLayout` (`layout.s`, which
ScreenBlocks assembles too) takes screen RAM and the colour offset from
it. Screen's and ScreenBlocks' inits clear the flag, so one a crash left
isn't trusted. The chain loader's filename must end below `LIBSHARED`
(`prgChain.s`), and Net's trampoline is `NET_TRAMP`, after it.
compilertestasm's `tmodetest` (sizes, scales, scroll),
`tmodetest2` (pages, with Screen and ScreenBlocks, ending with every
change made) and `tmodeclean` (the registers and window
`tmodetest2` recorded at `$1C00`) check it, in set 8.

## Net library

`src/lib/net` gives programs TCP/IP through Mega-IP (`net.pas`). Mega-IP
is the user's own stack, from the mega-ip repo; `src/lib/net/eth.bin` is a
copy of its build, and `make refresh-eth` there copies a newer one
(`MEGAIP`, `../mega-ip` by default). `eth.bin` runs from bank 4
(`$42000-$47FFF`, assembled for `$2000`) and bank 5 (`$50000-$515FF`),
which a compiled program doesn't use. `NetLoad` reads it into bank 4 with
`CHRIN`, from the program's unit or else unit 8. `src/lib/hdr/net.hdr` is
its pre-compiled header (`checkhdrs.sh` lists `net`). The disks depend on
`eth.bin` as well as `net.lib`, so a new `eth.bin` rebuilds them.

A call maps `$2000-$7FFF` to bank 4, which hides the program, so the
library's init copies a trampoline to `$1E00` (`tramp.s`). It turns
interrupts off, saves `$45-$48` (in `FPBASE`) and `$FB-$FE`, which Mega-IP
writes, MAPs `$2000-$7FFF` to offset `$40000` keeping MAPHI `$8300`, calls
with A, X, Y and Z, and puts back the SYS map (`$E000`/`$8300`). KERNAL
`JSRFAR` would overwrite `sp`, `sreg` and `ptr1` (its arguments are at
`$02-$09`). The wrappers are in `calls.s`. Mega-IP's byte send doesn't
translate PETSCII; `SetAsciiMode` only changes what is received.

compilertestasm's set 5 has the library and `eth.bin` on its disk: it runs
`netspike`, which checks every routine that needs no network, and compiles
`examples/telnet.pas`. The main disk has them too.

## Pre-compiled headers

`src/lib/hdr/*.hdr` are generated by the `mkhdr` app. Library changes mean regenerating them. `mkhdr` parses the unit and writes the records with `hdrWrite` (`src/shared/hdr/hdrwrite.s`), which a Pascal unit's TPU will use for its interface: it writes the header and every record reachable from a module's root declaration to the current output, and returns the count or an `HDR_ERR_*` code. `make TARGET=mega65 checkhdrs` in `src/apps/mkhdr` (`checkhdrs.sh`) runs `mkhdr` headless for each library and compares what it writes with `src/lib/hdr`; `savehdrs` copies them there.

## Compiled units (TPU)

A unit given to `compilerasm` or the editor as its source is compiled on
its own (unit mode) to `<unit>.tpu` (`tpu.inc`, `plans/tpu.md`).
`checkUnitMode` (`runcompiler.s`) sees the root is a unit; the resolver's
`addModuleUnit` puts it in the units list after `injectSystemUnit`, so it
is resolved, numbered from slot 0, type checked and written to icode as
in a program compile, and there is no code generation.

The `tpu` overlay (`src/overlays/tpuasm`) writes the file in two parts:

- `tpuBegin`, once the unit and the units it uses are parsed and before
  resolving, since the resolver changes the AST: the magic and versions,
  the source's CRC, the interface's CRC, the units it uses (System first,
  then its `Uses`) each with its interface CRC, and the interface section,
  to the temporary `zztpu`. The interface section is a pre-compiled header
  (`hdrWrite`) of a copy of the unit's root without the implementation's
  declarations or a leading `Uses` of System (the parser gives the first
  module it parses one). `hdrWrite` writes through `hdrOutVec`, so a first
  pass makes the section's CRC and length (`countByte`).
- `tpuFinish`, once icode has written the unit's icode file: `zztpu`, then
  the icode section, the icode file's length and bytes, to `<unit>.tpu`.

A CRC is CRC-16/CCITT ($1021, starting at $FFFF). Each routine erases
files before it opens any (a DOS command closes every open file). A TPU
that can't be written is `errUnitNotWritten`. The interface's records are
in the format of a library's `.hdr`, so it can be loaded the same way.
The records hold line numbers, so moving the interface's lines (a comment
above it) changes its CRC. dumpicode's `dumpTpu` dumps a TPU, and
`tputest` checks them (see "TPU Tests").

A unit with a TPU is loaded from it in place of its source (`tpuLoad`,
`tpuload.s`). Make (below) has brought it up to date first.
`tokenizeAndParseUnits` in the compiler apps tries `<unit>.hdr`, then
`<unit>.tpu` (it loads the overlay only if the file is there), then
`<unit>.pas`. `tpuLoad` reads the interface with the `.hdr` loader
(`hdrReadOpen`, which reads from the open file), adds the units the TPU
lists to the units list, and keeps in the `unit` its interface CRC and
the slot count from its icode header (`fromTpu`, `tpuSlots`, `ifCrc`).
The interface's variables come first in a unit's slots, so the resolver
numbers them from the interface alone, and `setUnitOffsets` ends the
unit's slots at its TPU's count (`tpuSlotsEnd`). `tpuBegin` gives such a
unit's recorded CRC to the units that use it.

icode writes no file for a unit loaded from its TPU, and lists it in the
imports as `ICODE_IMPORT_TPU` (`writeUnit` in `icodeImports.s`), so code
generation, which can't look for files (a DOS command would close the
code file), knows its code is the TPU's icode section. `genUnits` opens
`<unit>.tpu` and skips to that section (`skipToIcode`), and `deleteIcode`
leaves the TPU. dumpicode shows `IMP TPU name` and dumps the unit's TPU
(`dumpTpuFile`) after the program.

### Overlay units

`(* $Overlay *)` in a unit, before or after `Interface`, makes it an
overlay (`plans/overlays.md`; Phases 1 to 6, the front end, the call
form, the linker's placement, the overlay manager, the tests and routine
pointers, are done). `overlay` is a directive only inside
`(* $ *)` (`directiveWord` in the tokenizer), not a reserved word. In a
program, or a library, it is `errDirectiveUnitOnly`. The parser sets
`TYPE_FLAG_ISOVERLAY` in the unit's root `TYPE_UNIT` type (the bit
`TYPE_FLAG_ISDYNAMIC` has on arrays), which is in the interface section,
so a unit loaded from its TPU has it and the interface CRC changes with
it. `tpuBegin` writes `TPU_FLAG_OVERLAY`. The resolver gives
`SYMBOL_FLAG_OVERLAY` to an overlay unit's routines (`resolvingOverlay`
in `resolveUnits.s`) and to the names `injectUnit` copies from one.
`@` of one is allowed (`errOverlayRoutineAddress` is no longer reported):
icode gives its PRP the third operand `ICODE_CALL_OVERLAY`, and codegen
(`prpOper`, `ovlNumTag`) puts the overlay's number (`name.ovl`, or the
unit's own, `modName`, for a private routine) in `sreg+1` and calls the
linker symbol `ovlthunk` in place of `RT_PUSHEAX`.

Code generation doesn't use the AST, so icode marks overlays: the unit's
icode file has `ICODE_KIND_OVERLAY` (dumpicode's `HDR OVL`), which
`writeObjFile` makes `OBJ_FLAG_OVERLAY`; a `JSR` into an overlay unit
from another module has `ICODE_CALL_OVERLAY` (2) as its third operand
(`overlayCallKind` in `icodeExports.s`); and the program's startup calls
the unit's init block with `OIC`, not `UIC`. A call inside the unit is a
plain call. Codegen (`ovlCall.s`) makes them calls to the runtime's
overlay manager, `RT_CALLOVLROUTINE2` (or `RT_CALLOVLROUTINE` with a
level) and `RT_CALLOVLINIT`, followed by the overlay's number, a
`LINKADDR_LOW` relocation against the import `name.ovl`, and the
address. `objCurrent` ignores the overlay bit when it checks a unit's object's
flags. tputest 11 to 14 and compilertestasm's `objTests` check this.

The linker (`layoutOverlays` in `genObjCode.s`) numbers the overlay
units from 1 in the units list's order and defines `name.ovl` as the
number. It places the resident modules, the runtime's BSS, then the
overlay table (`ovltable`, `OVLTAB_*` in `rtlayout.inc`: the count, the
window, the cache bytes used, the overlay file's name and each overlay's
offset and length), its stub, and the window at the next page, as large
as the largest overlay. Every overlay unit is linked at the window, and
`heapbottom` is the window's end, so the size check and the dynamic
loader cover it. The overlays go back to back, after a load address of
$0000, to the PRG's name with `.ovl` (`zzprg.ovl` in the IDE, which
`deleteZzprg` deletes); they must fit the cache at `OVL_CACHE_BASE`
($52000, `OVL_CACHE_SIZE` $E000), or it's `errOverlayCacheOverflow`. A
program without overlays links as before. compilertestasm's `linkTests`
link `ovlcall`, and `ovllayout.py` checks its PRG and `ovlcall.ovl`
against the object files.

The overlay manager isn't in the runtime: in the core it cost a page of
`rtLow`, and the dynamic `telnet` example no longer fit. The runtime has
only the jump table entries, `RT_CALLOVLROUTINE` to `RT_CALLOVLINIT`,
which point at `noOverlays` (`rteUnimplementedRuntimeFeature`), and
`RT_RUNTIMEERROR`. The manager is `ovlmgr.inc` in linkerasm, which
`ovlmgr.s` assembles twice, at `OVLMGR_ORG_A` and `OVLMGR_ORG_B`
(`rtlayout.inc`). The linker writes it at the page after the table's
stub (`writeOvlMgr`), moving each byte the copies differ in (a high byte
of its own address) to that page. Its variables follow it, outside the
PRG, and the window is at the page after them. The header calls `rtinit`
first; with overlays, the linker defines that as the stub
(`OVL_STUB_SIZE`), which calls the real one (the static
`RT_RUNTIMEERRORINIT` or the dynamic loader) and then the manager's init
with the table's address, so the header didn't change. The init patches
the three jump table entries, which are in RAM in both modes. The first
switch reads the overlay file into the cache, a byte at a time with
32-bit stores (KERNAL `LOAD` into another bank isn't reliable), from
`DEVNUM`, so the exit handler is set if it is missing or short. A switch
is a DMA copy from the cache to the window. `callOvlRoutine` pushes the
caller's overlay and return address on a 64-entry return stack, switches,
and calls the routine through `RT_CALLROUTINE` with a thunk's bytes as
its inline bytes. The frame then returns to the thunk's `JMP ovlReturn`,
which pops the entry and puts the caller's overlay back if it had one.
`callOvlInit` runs an init block from its overlay and puts the window
back. An error prints "overlay " and raises `rteFileIOFailed` or
`rteStackOverflow` through `RT_RUNTIMEERROR`. `ovllayout.py` checks the
stub and the manager's place. compilertestasm's `ovlrun` (set 1's first
program) runs overlay units: init blocks, calls from resident code,
overlay to overlay, overlay to resident to overlay, String results and
switches in a loop. Set 1 (dynamic) and set 6 (static) run it and
`ovlbasic` (unit variables, Var parameters), `ovlcross` (overlay to
overlay to resident and back into the first), `ovlrecur` (mutual
recursion, 51 return stack entries) and `ovlstr` (literals and String
results across switches, with a leak loop). A unit can't use a unit
that uses it, so `ovlcross` and `ovlrecur` call back into an overlay
through a routine pointer to a resident program function (they were
written before `@` could name an overlay routine). `ovlbig` is an error
test: its units, made by `mkovlbig.py`, overflow the cache. `ovltest.sh`
(sets 1 and 6) runs the compile-only `ovlfail` without its `.ovl`, with
one a byte short or long, and with the right one, which overflows the
return stack, and `ovlirq`, whose raster callback is an overlay
routine; each must print the manager's error and return to BASIC.

`@` of an overlay routine is a thunk the manager makes when the program
runs (`ovlMakeThunk`, at `ovlthunk`): a pool of `OVL_THUNKS` (40) in its
variables, each `JSR ovlPtrCall`, the overlay and the address, found
again by overlay and address, so two `@` of one routine are equal (a
41st is `rteOutOfMemory`). A thunk is reached through JRP or
`rtLibCallRoutine`, with the routine's frame already active, so
`ovlPtrCall` pushes the frame's return address (at `stackP - 8`) and the
current overlay on the return stack, writes `ovlReturn - 1` there,
switches and jumps to the routine. With the I flag set (an interrupt
callback) it raises `rteUnimplementedRuntimeFeature` instead. The
manager's variables follow it, so `ovllayout.py` counts the pool.
compilertestasm's `ovlptr` (sets 1 and 6) calls such pointers from the
program, a resident unit and an overlay, taken in each kind of module
and in a loop, and tputest 15 checks PRP's operand.

### Make

`runCompiler` in `compilerasm`, the editor and compilertestasm first
brings the file's units up to date, as Turbo Pascal's Make did. It calls
`tpuMake` (`tpumake.s` in the tpu overlay) until it names no unit,
compiling each one it names on its own (`compileFile` in unit mode), then
compiles the file. A unit's compile error stops it. The editor keeps one
build result for them all.

`tpuMake` walks the units the file uses, depth first, and names the first
one whose TPU isn't current. It reads each unit's source without parsing
it (`scanSource`): the source's CRC, as `tpuBegin` makes it, and the
names after `Uses`, outside comments and strings, with System first. A
unit with a `.hdr` or `Implementation Library` is a library and is never
compiled. A TPU is current when it has this TPU and icode version, its
source's CRC, and the interface CRC of each unit it lists: a unit's from
its own current TPU, a library's made from its `.hdr` (`interfaceCrc`,
then `astFree`). A library parsed from its `.pas` has none to compare,
and a unit with no source keeps its TPU. A unit met again while its own
units are walked is `errCircularUnitReference`, reported in its source;
the file being compiled is in the walk too. Nothing is kept between
calls, since the overlays loaded in between overwrite its BSS: the walk
starts again from the files. The caller's buffer holds the last name, so
the same unit twice in a row (its compile left the TPU stale) is
`errUnitNotWritten`. A DOS command closes every open file, so each file
is read whole (its names into a list in the heap) before the next check.

F8 in the editor is Rebuild all (`EDITOR_LOOP_REBUILD`; the debug key
is F10). `runCompiler` first calls `tpuClean`, the same walk, which
erases the TPU and object of each unit make could compile in place of
checking it, so the loop compiles them all and code generation makes
every unit's code again. A unit compile that fails after
`tpuBegin` calls `tpuAbort` (`tpu.s`), which erases `zztpu` and the
unit's icode file; the unit's old TPU stays, stale by its source's CRC.
The editor runs nothing after compiling a unit (`runCompiler` returns
the carry clear). compilertestasm's `mkbad` is an error test whose unit,
MkErr, has a type error: `compileUnit` frees it, aborts and fails the
step unless both files are gone, and returns the error to `runCompiler`,
which checks it as an error test's.

## Non-negotiables

- NEVER reference any C code when debugging or writing code.
- NEVER modify any C code or C header files.
- When adding new behavior, add or update tests for that component.
- NEVER commit to Git without permission.
