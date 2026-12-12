# Library Memory

A compiled program, its runtime and its libraries are in bank 0, below
$C000. Some libraries also use memory outside the program, at fixed
addresses. This page lists them, so a library or a program that uses
memory of its own can stay clear of them.

| Library  | Memory                | Use                                   |
|----------|-----------------------|---------------------------------------|
| (shared) | $1D00 - $1DFF         | The shared library area (*Shared Library Area*) |
| Net      | $1E00 - $1EF9         | Its trampoline                        |
| Net      | $42000 - $47FFF       | Mega-IP                               |
| Net      | $50000 - $515FF       | Mega-IP                               |
| Fonts    | $1E700 - $1F6FF       | *FontArea*, *FontArea2* (the program's choice) |
| TextMode | $40800 - $41FFF       | Page 0, after *SetTextSize*           |
| TextMode | $12000 - $137FF       | Page 1                                |
| TextMode | $FF82000 - $FF837FF   | Page 1's color RAM                    |
| TextMode | $FF84000 - $FF857FF   | Page 0's color RAM, after *SetTextSize* |

Some of these can't be used at once:

  - TextMode's page 1 and the graphics modes' screen share $12000, so a
    program can't use both. The shared library area's owner byte says
    which library has the block, and TextMode clears page 1 again if
    another library took it.
  - The KERNAL's 80x50 screen is at $40800 too, so *SetTextSize* in a
    program that starts in 80x50 draws over it.

The overlay manager's cache, for programs with overlay units, is at
$52000 - $5FFFF.
