#!/usr/bin/env python3
"""Writes ovlbig.pas's overlay unit OvlG<n> to standard output.

usage: mkovlbig.py <n>

The unit is an overlay with one procedure, G<n>Write, that writes LINES
string literals of its own, each different, so the unit's code and
literals come to about 22K. Three of them are more than the overlay
cache holds (OVL_CACHE_SIZE, 56K), which ovlbig.pas checks. A source line
can't be longer than 80 characters, so each literal is 66.
"""

import sys

LINES = 300
LITERAL_LEN = 66
FILLER = 'abcdefghijklmnopqrstuvwxyz0123456789'


def literal(unit, line):
    head = f'g{unit} line {line:03d} '
    tail = ''
    i = line + unit
    while len(head) + len(tail) < LITERAL_LEN:
        tail += FILLER[i % len(FILLER)]
        i += 7
    return head + tail


def main():
    if len(sys.argv) != 2 or not sys.argv[1].isdigit():
        sys.exit('usage: mkovlbig.py <n>')
    n = int(sys.argv[1])
    out = [
        '// Made by mkovlbig.py for ovlbig.pas: an overlay unit of about',
        '// 22K of string literals and code.',
        '',
        f'Unit OvlG{n};',
        '',
        '(* $Overlay *)',
        '',
        'Interface',
        '',
        f'Procedure G{n}Write;',
        '',
        'Implementation',
        '',
        f'Procedure G{n}Write;',
        'Begin',
    ]
    for line in range(LINES):
        text = f"Writeln('{literal(n, line)}');"
        assert len(text) <= 80, text
        out.append(text)
    out += ['End;', '', 'End.']
    sys.stdout.write('\n'.join(out) + '\n')


if __name__ == '__main__':
    main()
