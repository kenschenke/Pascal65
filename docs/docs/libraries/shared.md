# Shared Library Area

A library can't call another library's routines, so libraries that must
agree on something share it through a block of memory, the shared
library area, at $1D00 - $1DFF. `src/asminc/libshared.inc` gives its
layout; a library that uses it includes that file.

The area is a fixed format that every library relies on. Fields are
only ever added at the end of a section, and the version byte changes
when the header does.

## Header

| Offset | Size | Contents                                          |
|--------|------|---------------------------------------------------|
| `$00`  | 2    | Signature: `'L'`, `'S'` (ASCII)                   |
| `$02`  | 1    | Version, 1                                        |
| `$03`  | 1    | Who has the $12000 block: 0 none, 1 Graphics, 2 TextMode |
| `$04`  | 12   | Reserved                                          |

A library that finds no signature or another version writes the header,
with no owner. Memory holds random values when a MEGA65 is turned on,
and a program that crashes skips its libraries' cleanup, so a library
trusts what another left only as its section says.

## Sections

| Offset | Size | Section                                           |
|--------|------|---------------------------------------------------|
| `$10`  | 32   | Graphics (planned)                                |
| `$30`  | 32   | Drawing state (planned)                           |
| `$50`  | 16   | TextMode: the draw page                           |
| `$60`  | 160  | Free                                              |

### TextMode

| Offset | Size | Contents                                          |
|--------|------|---------------------------------------------------|
| `$50`  | 1    | Flags: bit 0, the addresses below are the draw page |
| `$51`  | 1    | The draw page's number                            |
| `$52`  | 4    | The draw page's screen RAM, 28 bits               |
| `$56`  | 2    | The draw page's color RAM offset (as COLPTR)      |

While bit 0 of the flags is set, the Screen and ScreenBlocks libraries
draw and read at these addresses instead of the page the VIC-IV shows.
TextMode is the only library that writes the section. Each library that
reads it clears the flags in its init, so a draw page that a crashed
program left is never used, and TextMode clears them again in its
cleanup.
