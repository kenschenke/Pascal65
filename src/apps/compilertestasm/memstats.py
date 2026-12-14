#!/usr/bin/env python3
#
# Prints the heap measurements the memstats target records (memstats.s,
# plans/compilermem.md).
#
# usage: memstats.py <d81 file>
#
# Each compile's record is a SEQ file on the disk, ms00 for the first, then
# ms01 and on. It holds the source's name (16 bytes,
# PETSCII, zero-padded), the number of entries, then each entry: a stage's
# letter (PETSCII) and the heap's statistics when the stage ended
# (HEAPSTATS in heapstats.inc). The current values are what was allocated
# then; the peaks are the most during the stage.
#
# "used" is the bytes in allocated blocks. "span" is what the heap's banks
# can no longer give a new block: every block up to each bank's last, free
# or not, and the MAT, 2 bytes a block. A compile runs out of memory when
# its span reaches the heap's capacity (CAPACITY) and nothing free fits.

import os
import struct
import subprocess
import sys

# The banks in asmlib's memheap.s: each bank's top less its bottom
CAPACITY = (0x1F6FA - 0x12000) + (0x4FFFA - 0x42000) + (0x5EFFA - 0x50000)

STAGES = {
    'S': 'start',
    'T': 'tokenize',
    'P': 'parse',
    'N': 'units parsed',
    'U': 'unit interface (tpuBegin)',
    'R': 'resolve',
    'K': 'type check',
    'I': 'icode',
    'F': 'bodies freed',
    'G': 'code generation',
    'A': 'AST freed',
    'L': 'link',
    'W': 'unit TPU written',
    '!': 'runtime error',
}

NAME_SIZE = 16
STATS = struct.Struct('<3sH3s3sH3s')
ENTRY_SIZE = 1 + STATS.size


def petscii(b):
    """The ASCII for a PETSCII byte: unshifted letters are lower case"""
    if 0x41 <= b <= 0x5A:
        return chr(b + 0x20)
    if 0xC1 <= b <= 0xDA:
        return chr(b - 0x80)
    return chr(b)


def u24(b):
    return b[0] | b[1] << 8 | b[2] << 16


def read_records(data):
    records = []
    pos = 0
    while pos < len(data):
        if pos + NAME_SIZE + 1 > len(data):
            sys.exit(f"memstats: a record is cut short at {pos}")
        name = ''.join(petscii(b) for b in data[pos:pos + NAME_SIZE]
                       if b != 0)
        count = data[pos + NAME_SIZE]
        pos += NAME_SIZE + 1
        entries = []
        for _ in range(count):
            raw = data[pos:pos + ENTRY_SIZE]
            if len(raw) < ENTRY_SIZE:
                sys.exit(f"memstats: {name}'s entries are cut short")
            used, blocks, span, pused, pblocks, pspan = \
                STATS.unpack(raw[1:])
            entries.append({
                'stage': petscii(raw[0]),
                'used': u24(used), 'blocks': blocks, 'span': u24(span),
                'peakUsed': u24(pused), 'peakBlocks': pblocks,
                'peakSpan': u24(pspan),
            })
            pos += ENTRY_SIZE
        records.append((name, entries))
    return records


def read_files(d81):
    """The records' files, ms00 on, read from the disk with c1541 until
    one is missing. c1541 can't open a Linux path, so it runs in the
    image's directory and copies each file there."""
    d81 = os.path.abspath(d81)
    where = os.path.dirname(d81)
    tmp = os.path.join(where, 'memstats.tmp')
    data = b''
    for n in range(100):
        if os.path.exists(tmp):
            os.remove(tmp)
        subprocess.run(['c1541', os.path.basename(d81), '-read',
                        f'ms{n:02d},s', 'memstats.tmp'], cwd=where,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        if not os.path.exists(tmp):
            break
        with open(tmp, 'rb') as f:
            data += f.read()
    if os.path.exists(tmp):
        os.remove(tmp)
    return data


def peak(entries, key):
    """The largest value of key over the stages, and its stage"""
    best = max(entries, key=lambda e: e[key])
    return best[key], best['stage']


def print_record(name, entries):
    print(name)
    print(f"  {'stage':<27}{'used':>8}{'blocks':>7}{'span':>8}"
          f"{'peak used':>11}{'blocks':>7}{'peak span':>11}")
    for e in entries:
        label = f"{e['stage']} {STAGES.get(e['stage'], '?')}"
        print(f"  {label:<27}{e['used']:>8}{e['blocks']:>7}{e['span']:>8}"
              f"{e['peakUsed']:>11}{e['peakBlocks']:>7}{e['peakSpan']:>11}")
    print()


def main():
    if len(sys.argv) != 2:
        sys.exit("usage: memstats.py <d81 file>")
    records = read_records(read_files(sys.argv[1]))
    if not records:
        sys.exit("memstats: the disk has no records (ms00)")

    print(f"Heap capacity: {CAPACITY} bytes\n")
    for name, entries in records:
        print_record(name, entries)

    print("Peaks (the stage each was reached in; free is capacity less "
          "peak span)")
    print(f"  {'compile':<17}{'peak used':>10}{'':>3}{'blocks':>7}"
          f"{'peak span':>11}{'':>3}{'free':>8}")
    for name, entries in records:
        pu, pus = peak(entries, 'peakUsed')
        blocks = max(entries, key=lambda e: e['peakUsed'])['peakBlocks']
        ps, pss = peak(entries, 'peakSpan')
        print(f"  {name:<17}{pu:>10} {pus} {blocks:>7}{ps:>11} {pss} "
              f"{CAPACITY - ps:>8}")
    print()

    # Each library's interface, against memnone, which uses none
    base = next((e for n, e in records if n == 'memnone.pas'), None)
    libs = [(n, e) for n, e in records
            if n.startswith('mem') and n != 'memnone.pas']
    if base and libs:
        def at(entries, stage, key):
            return next((e[key] for e in entries if e['stage'] == stage), 0)
        print("Library interfaces: what each program that uses one library "
              "needs over memnone")
        print(f"  {'compile':<17}{'parsed':>8}{'resolved':>10}"
              f"{'checked':>9}{'peak used':>11}{'peak span':>11}")
        for name, entries in libs:
            d = [at(entries, s, 'used') - at(base, s, 'used')
                 for s in 'NRK']
            pu = peak(entries, 'peakUsed')[0] - peak(base, 'peakUsed')[0]
            ps = peak(entries, 'peakSpan')[0] - peak(base, 'peakSpan')[0]
            print(f"  {name:<17}{d[0]:>8}{d[1]:>10}{d[2]:>9}{pu:>11}"
                  f"{ps:>11}")


if __name__ == '__main__':
    main()
