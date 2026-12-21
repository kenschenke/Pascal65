# Building Pascal65

If you wish to experiment with Pascal65 or make changes, this document
describes the build process. You do not need any of this if you simply
want to use Pascal65.

Pascal65 is written entirely in 4510 assembly language and runs natively
on the MEGA65. It is cross-assembled on a PC and packaged into a D81 disk
image, which you can run in the Xemu emulator or copy to a real MEGA65.

## Build Tool Requirements

The build is driven by GNU make and is designed for a \*nix environment.
The author builds under the Windows Subsystem for Linux (WSL). The
process should also work on Linux or macOS.

| Tool | Source | Used for |
|------|--------|----------|
| `make` | GNU make | Driving the build |
| `ca65`, `ld65` | [cc65](https://cc65.github.io/) | Assembling and linking every program, overlay and library |
| `c1541` | [VICE](https://vice-emu.sourceforge.io/) | Creating D81 disk images |
| `petcat` | VICE | Converting text files and Pascal sources to PETSCII |
| `dos2unix` | dos2unix package | Normalizing line endings before `petcat` |
| `python3` | Python 3 | Generator scripts (themes, runtime packages, library relocation tables, test tables) |
| `sed`, `cmp`, `sha256sum`, `timeout` | coreutils / sed | Dependency files, test harness, checksums |
| `xmega65` | [Xemu](https://github.com/lgblgblgb/xemu) | Running Pascal65 and the test suites |
| `mega65_ftp`, `etherload` | [mega65-tools](https://github.com/MEGA65/mega65-tools) | Optional: copying disk images to a real MEGA65 |

Only the cc65 assembler and linker are used. The C compiler (`cc65`) is
not needed; Pascal65 was once written in C, and that code remains in the
repository only for reference.

All of these commands must be on your `PATH`.

### Notes for WSL

Under WSL you can use the Windows builds of `ca65`, `ld65`, `c1541`,
`petcat` and `xmega65.exe`, which WSL runs through interop. A few things
to know:

- Windows programs can't open `/mnt/c/...` paths. The Makefiles always
  change into a directory first and pass relative paths, so this only
  matters if you run these tools by hand.
- Run make from a login shell, so your profile puts the tools on the
  `PATH`. From a Windows prompt, for example:

    ```
    wsl bash -lc "make TARGET=mega65"
    ```

- The Windows emulator is named `xmega65.exe`. The test harness runs
  `xmega65` unless you tell it otherwise, so set
  `XMEGA65=xmega65.exe` before running the tests.
- `make`, `sed`, `dos2unix` and `python3` must be the Linux versions.

## Getting the Source

```
git clone https://github.com/kenschenke/Pascal65.git
cd Pascal65
```

## Building

To build Pascal65 run this command from the root of the repo.

```
make TARGET=mega65
```

`mega65` is the default target, so `make` alone does the same thing.

The build assembles the IDE, the command-line compiler, every compiler
overlay, the runtime library and the Pascal libraries, then writes them
to disk images in `bin/mega65`:

| File | Contents |
|------|----------|
| `pascal65.d81` | The IDE, compiler, overlays, runtime, libraries, examples and help |
| `hangman.d81` | The Hangman example game on its own bootable disk |
| `chuckaluck.d81` | The Chuck-a-luck example game on its own bootable disk |

### Building One Component

Every program, overlay and library has its own Makefile. Running make in
its directory builds just that component, which is much faster while you
work on it:

```
cd src/overlays/parserasm
make TARGET=mega65
```

Programs are in `src/apps`, overlays in `src/overlays` and libraries
(including the shared runtime code, `asmlib`, and the compiled programs'
runtime, `runtime`) in `src/lib`. Rebuild from the root afterwards to
update the disk image.

The linker configuration for each component enforces the MEGA65 memory
map. If a program or overlay grows past the space it has, the link fails
rather than producing a program that overwrites something else.

### Cleaning

```
make TARGET=mega65 clean
```

removes the objects, binaries and disk images, including the work disk
used by `make runwork` (below).

## Running

To run Pascal65 in the Xemu emulator, run:

```
make TARGET=mega65 run
```

This mounts `pascal65.d81` as unit 8 and a blank disk, made fresh each
time, as unit 9. At startup Pascal65 offers to turn the blank disk into
a work disk (see [Work Disks](workdisks.md)).

To keep your work between runs, use:

```
make TARGET=mega65 runwork
```

This mounts a work disk, `bin/mega65/work.d81`, as unit 9. It is created
the first time and kept until `make clean`.

Many of the test programs have their own `run` target, which starts that
program in the emulator so you can watch it.

### Running on a Real MEGA65

```
make TARGET=mega65 load
```

copies `pascal65.d81` to the MEGA65's SD card with `mega65_ftp` and
starts the IDE with `etherload`. Both need an Ethernet connection to the
MEGA65.

## Testing

Pascal65 has a large automated test suite. Each suite is a MEGA65 program
that runs in the emulator without a window, at full speed, and prints
`RESULT: PASS` or `RESULT: FAIL` on its last screen. The harness
(`src/apps/testcommon/runtest.sh`) saves that screen and looks for the
result. A suite that hangs, crashes or ends without a result fails, and
its final screen is printed.

Run the tests after any change.

### Running All the Tests

The tests must run with the memory checks in `asmlib` turned on. These
checks catch double frees, use of freed memory and a corrupted heap.
They are off in a normal build, so running the tests takes three steps:

1. Rebuild asmlib with the checks:

    ```
    make -C src/lib/asmlib TARGET=mega65 MEMCHECK=1
    ```

2. Run every suite from the root:

    ```
    make TARGET=mega65 test
    ```

3. Whether the tests pass or fail, rebuild asmlib without the checks:

    ```
    make -C src/lib/asmlib TARGET=mega65 MEMCHECK=0
    ```

Step 3 must say `MEMCHECK=0`. asmlib remembers the last setting, so
building without it keeps the checks in. If you forget step 1, every
suite fails at once with "asmlib has no memory checks".

`make test` first checks the theme generator, then runs the suites in
order and stops at the first one that fails. A full run takes a while;
the compiler suite alone compiles and runs dozens of programs across
four sets of disk images.

### The Test Suites

| Suite | Tests |
|-------|-------|
| `tokenizertest` | The tokenizer |
| `parsertest` | The parser: the AST it builds and the errors it reports |
| `resolvertest` | Name resolution and symbol tables |
| `typechecktest` | The type checker's results, errors and warnings |
| `icodetest` | Intermediate code generation |
| `tputest` | Compiled units (TPU files) |
| `compilertestasm` | Compiles Pascal programs and runs them, in four sets of disks |
| `memtest` | The compiler's memory heap |
| `membuftest` | asmlib's memory buffers |
| `runtimetest` | The runtime library linked into compiled programs |
| `editortest` | The editor, driven by scripted keystrokes |
| `themestest` | Theme files and the theme screen |
| `workdisktest` | Work disk detection and creation |
| `compilerasm` | The command-line compiler with a work disk |

### Running One Suite

Each suite lives in `src/apps/<suite>` and can be run alone:

```
cd src/apps/parsertest
make TARGET=mega65 test
```

asmlib must still be built with `MEMCHECK=1`, as above.

Several suites can run only some of their tests, which is handy when one
fails, since the screen dump shows only the last screen. For example:

```
make TARGET=mega65 test TESTSEL="-D FIRST_TEST=5 -D LAST_TEST=5"
```

### Timeouts

Each suite gets 900 seconds. Set `TEST_TIMEOUT` (in seconds) to change
it. A suite that times out leaves no screen to look at.

Under WSL, a timeout stops the shell wrapper but not the Windows
`xmega65.exe`, which keeps running and holds its disk image open. The
next run then fails with "Permission Denied". End the leftover
`xmega65.exe` in Task Manager (or with `taskkill /IM xmega65.exe /F`)
before trying again.

### Coverage

Most suites have a `coverage` target:

```
cd src/apps/parsertest
make TARGET=mega65 coverage
```

It runs the suite against a copy of the code under test with a probe at
every basic block and lists the lines that never ran in
`bin/mega65/coverage.txt`. Like `test`, it needs asmlib built with
`MEMCHECK=1`.

### Writing Pascal Tests

Keep these limits in mind when you write Pascal programs for the tests:

- Use `//` or `(* *)` comments. The compiler doesn't support `{ }`
  comments.
- Source lines can be at most 120 characters, comments included. The
  editor cuts a longer line to 120 characters when it opens the file.
