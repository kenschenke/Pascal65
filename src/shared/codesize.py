#!/usr/bin/env python3
#
# codesize.py
#
# Tallies the runtime calls in a compiled program's Pascal code
# (plans/codesize.md). It reads asm.inc for the runtime's jump table, finds
# the program's header from the JMP at $2011 and counts the JSRs to each
# entry from there to the end of the PRG, skipping the bytes each call
# routine takes after its JSR. Data (string literals, initialized arrays)
# is mixed in with the code, so a count is close but not exact.
#
# usage: codesize.py tally <prg>...
#        codesize.py compare <before.prg> <after.prg>
#        codesize.py summary <prg>...
#
#   tally    prints each program's size, heap and the count of each entry,
#            then the patterns the plan's items would change
#   compare  prints both programs' counts side by side, entry by entry
#   summary  prints one line a program: size, Pascal code, heap, calls
#
# --asm <file> names asm.inc (default: src/asminc/asm.inc beside this
# script's directory).

import os
import re
import sys

LOAD_ADDR = 0x2001
ENTRY_JMP = 0x2011

# Offsets in the program header (rtlayout.inc and prgHeader.s)
HDR_HEAPBOTTOM_L = 62
HDR_HEAPBOTTOM_H = 64
HDR_HEAPTOP_L = 54
HDR_HEAPTOP_H = 58

# The bytes each call routine takes after its JSR (callframe.s, asm.inc)
INLINE = {
    'RT_PUSHBYTEINLINE': 1,
    'RT_PUSHINTINLINE': 2,
    'RT_PUSHVARINLINE': 3,
    'RT_PUSHGLOBALINLINE': 2,
    'RT_PUSHGLOBALADDR': 1,
    'RT_ASSIGNINLINE': 2,
    'RT_ASSIGNSTRINLINE': 1,
    'RT_COMPINLINE': 3,
    'RT_ADDINLINE': 3,
    'RT_SUBINLINE': 3,
    'RT_BRANCHIFFALSE': 2,
    'RT_BRANCHIFTRUE': 2,
    'RT_COMPBRANCHFALSE': 5,
    'RT_COMPBRANCHTRUE': 5,
    'RT_CONVERTINLINE': 2,
    'RT_CALLROUTINE': 3,
    'RT_CALLLIBROUTINE': 3,
    'RT_CALLROUTINE2': 2,
    'RT_CALLLIBROUTINE2': 2,
    'RT_CALLROUTINEN': 4,
    'RT_CALLROUTINE2N': 3,
    'RT_CALLLIBROUTINE2N': 3,
    'RT_POPFRAMEN': 1,
    'RT_CALLOVLROUTINE': 4,
    'RT_CALLOVLROUTINE2': 3,
    'RT_CALLOVLINIT': 3,
    'RT_PUSHVARINLINE2': 2,
    'RT_PUSHVARADDR2': 1,
    'RT_ASSIGNGLOBAL': 3,
    'RT_ASSIGNVAR2': 3,
    'RT_ASSIGNSTRGLOBAL': 2,
    'RT_ASSIGNSTRVAR2': 2,
}

# Flags in a comparison's third byte (asm.inc)
RT_COMP_AND = 0x80
RT_COMP_OR = 0x40

OC_JSR = 0x20
OC_LDA_IMM = 0xA9
OC_LDX_IMM = 0xA2


def readJumpTable(asmInc):
    """Returns {address: name} and (base, size) from asm.inc."""
    text = open(asmInc).read()
    base = int(re.search(r'^RT_BASE\s*=\s*\$([0-9A-Fa-f]+)', text,
                         re.M).group(1), 16)
    size = int(re.search(r'^RT_JMPTBL_SIZE\s*=\s*\$([0-9A-Fa-f]+)', text,
                         re.M).group(1), 16)
    entries = {}
    for m in re.finditer(r'^(RT_\w+)\s*=\s*RT_BASE\s*\+\s*(\d+)', text,
                         re.M):
        entries[base + int(m.group(2))] = m.group(1)
    return entries, base, size


class Program:
    def __init__(self, path, table):
        entries, base, size = table
        data = open(path, 'rb').read()
        if len(data) < 4 or data[0] | (data[1] << 8) != LOAD_ADDR:
            raise ValueError('%s: not a PRG loaded at $2001' % path)
        self.path = path
        self.name = os.path.basename(path)
        self.mem = data[2:]
        self.size = len(data)
        self.end = LOAD_ADDR + len(self.mem)

        jmp = self.off(ENTRY_JMP)
        if self.mem[jmp] != 0x4C:
            raise ValueError('%s: no JMP at $2011' % path)
        self.header = self.mem[jmp + 1] | (self.mem[jmp + 2] << 8)
        # A static program's jump table is filled; a dynamic one's is empty
        self.static = self.mem[self.off(base)] == 0x4C
        h = self.off(self.header)
        self.heapBottom = self.mem[h + HDR_HEAPBOTTOM_L] | \
            (self.mem[h + HDR_HEAPBOTTOM_H] << 8)
        self.heapTop = self.mem[h + HDR_HEAPTOP_L] | \
            (self.mem[h + HDR_HEAPTOP_H] << 8)

        self.calls = self.scan(entries, base, size)

    def off(self, addr):
        return addr - LOAD_ADDR

    def byte(self, addr):
        return self.mem[self.off(addr)]

    def scan(self, entries, base, size):
        """Returns a list of (address, entry name, inline bytes)."""
        calls = []
        addr = self.header
        while addr + 2 < self.end:
            if self.byte(addr) == OC_JSR:
                target = self.byte(addr + 1) | (self.byte(addr + 2) << 8)
                if base <= target < base + size and target in entries:
                    name = entries[target]
                    n = INLINE.get(name, 0)
                    ops = bytes(self.mem[self.off(addr + 3):
                                         self.off(addr + 3 + n)])
                    calls.append((addr, name, ops))
                    addr += 3 + n
                    continue
            addr += 1
        return calls

    @property
    def codeBytes(self):
        return self.end - self.header

    @property
    def heap(self):
        return self.heapTop - self.heapBottom

    def counts(self):
        c = {}
        for _, name, _ in self.calls:
            c[name] = c.get(name, 0) + 1
        return c

    def patterns(self):
        """Counts the runs the plan's items change."""
        p = {}

        def inc(key, n=1):
            p[key] = p.get(key, 0) + n

        calls = self.calls
        for i, (addr, name, ops) in enumerate(calls):
            nxt = calls[i + 1] if i + 1 < len(calls) else None
            # The next call follows this one's bytes at once
            adjacent = nxt is not None and \
                nxt[0] == addr + 3 + INLINE.get(name, 0)
            # The level and offset loads before a JSR (pushVarAddr)
            lda = addr - 4 >= self.header and \
                self.byte(addr - 4) == OC_LDA_IMM and \
                self.byte(addr - 2) == OC_LDX_IMM
            level = self.byte(addr - 3) if lda else None

            if name == 'RT_PUSHBYTEINLINE':
                inc('byte literal')
                if ops[0] in (0, 1):
                    inc('byte literal %d' % ops[0])
            elif name in ('RT_PUSHZERO', 'RT_PUSHONE'):
                inc('byte literal')
                inc('byte literal %d' % (name == 'RT_PUSHONE'))
                inc('byte literal, 0 or 1 (merged)')
            elif name == 'RT_PUSHVARINLINE2':
                inc('read var, level 2')
                inc('read var, level 2 (merged)')
            elif name == 'RT_PUSHVARADDR2':
                inc('var address, level 2')
                inc('var address, level 2 (merged)')
            elif name in ('RT_ASSIGNGLOBAL', 'RT_ASSIGNSTRGLOBAL'):
                inc('assign')
                inc('assign var, level 1 (global)')
                inc('assign var, level 1 (merged)')
            elif name in ('RT_ASSIGNVAR2', 'RT_ASSIGNSTRVAR2'):
                inc('assign')
                inc('assign var, level 2')
                inc('assign var, level 2 (merged)')
            elif name == 'RT_PUSHVARINLINE':
                inc('read var, level %d' % ops[0])
            elif name == 'RT_PUSHGLOBALINLINE':
                inc('read var, level 1 (global)')
            elif name == 'RT_PUSHVARADDR':
                inc('var address, level %s' %
                    (level if level is not None else '?'))
                if adjacent and nxt[1] in ('RT_ASSIGNINLINE',
                                           'RT_ASSIGNSTRINLINE'):
                    inc('assign var, level %s' %
                        (level if level is not None else '?'))
            elif name == 'RT_PUSHGLOBALADDR':
                inc('var address, level 1 (global)')
                if adjacent and nxt[1] in ('RT_ASSIGNINLINE',
                                           'RT_ASSIGNSTRINLINE'):
                    inc('assign var, level 1 (global)')
            elif name == 'RT_COMPINLINE':
                inc('compare')
                if ops[2] & (RT_COMP_AND | RT_COMP_OR):
                    inc('compare, And or Or merged')
                if adjacent and nxt[1] in ('RT_BRANCHIFFALSE',
                                           'RT_BRANCHIFTRUE'):
                    inc('compare, then branch')
            elif name in ('RT_COMPBRANCHFALSE', 'RT_COMPBRANCHTRUE'):
                inc('compare')
                inc('compare and branch (merged)')
                if ops[2] & (RT_COMP_AND | RT_COMP_OR):
                    inc('compare, And or Or merged')
            elif name in ('RT_CALLROUTINE', 'RT_CALLROUTINE2',
                          'RT_CALLLIBROUTINE', 'RT_CALLLIBROUTINE2'):
                inc('call')
                if adjacent and nxt[1] == 'RT_POPFRAMEN':
                    inc('call, then popFrameN')
            elif name in ('RT_CALLROUTINEN', 'RT_CALLROUTINE2N',
                          'RT_CALLLIBROUTINE2N'):
                inc('call')
                inc('call and popFrameN (merged)')
            elif name in ('RT_ASSIGNINLINE', 'RT_ASSIGNSTRINLINE'):
                inc('assign')
            elif name == 'RT_PUSHEAX':
                if adjacent and nxt[1] == 'RT_POPEAX':
                    inc('pushEax, then popEax')
        return p


def loadTable(argv):
    asmInc = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                          '..', 'asminc', 'asm.inc')
    if '--asm' in argv:
        i = argv.index('--asm')
        asmInc = argv[i + 1]
        del argv[i:i + 2]
    return readJumpTable(asmInc)


def shortName(name):
    return name[3:].lower() if name.startswith('RT_') else name


def describe(prog):
    print('%s: %d bytes, %s, header $%04X, Pascal code %d bytes' %
          (prog.name, prog.size, 'static' if prog.static else 'dynamic',
           prog.header, prog.codeBytes))
    print('  heap $%04X-$%04X, %d bytes' %
          (prog.heapBottom, prog.heapTop, prog.heap))


def tally(progs):
    for prog in progs:
        describe(prog)
        counts = prog.counts()
        total = sum(counts.values())
        print('  %d runtime calls' % total)
        for name, n in sorted(counts.items(), key=lambda x: (-x[1], x[0])):
            print('    %-24s %5d' % (shortName(name), n))
        print('  patterns')
        for key, n in sorted(prog.patterns().items()):
            print('    %-32s %5d' % (key, n))
        print()


def compare(a, b):
    describe(a)
    describe(b)
    print('  size %+d, Pascal code %+d, heap %+d' %
          (b.size - a.size, b.codeBytes - a.codeBytes, b.heap - a.heap))
    print()
    ca, cb = a.counts(), b.counts()
    print('  %-32s %7s %7s %7s' % ('entry', 'before', 'after', 'change'))
    for name in sorted(set(ca) | set(cb)):
        x, y = ca.get(name, 0), cb.get(name, 0)
        mark = '' if x == y else ' %+7d' % (y - x)
        print('  %-32s %7d %7d%s' % (shortName(name), x, y, mark))
    print()
    pa, pb = a.patterns(), b.patterns()
    print('  %-32s %7s %7s' % ('pattern', 'before', 'after'))
    for key in sorted(set(pa) | set(pb)):
        x, y = pa.get(key, 0), pb.get(key, 0)
        mark = '' if x == y else ' %+7d' % (y - x)
        print('  %-32s %7d %7d%s' % (key, x, y, mark))


def summary(progs):
    print('%-16s %7s %4s %7s %7s %6s' %
          ('program', 'size', 'mode', 'pascal', 'heap', 'calls'))
    for prog in progs:
        print('%-16s %7d %4s %7d %7d %6d' %
              (prog.name, prog.size, 'st' if prog.static else 'dyn',
               prog.codeBytes, prog.heap, len(prog.calls)))


def main(argv):
    table = loadTable(argv)
    if len(argv) < 3 or argv[1] not in ('tally', 'compare', 'summary'):
        print('usage: codesize.py [--asm asm.inc] tally|summary <prg>...\n'
              '       codesize.py [--asm asm.inc] compare <before> <after>',
              file=sys.stderr)
        return 2
    mode = argv[1]
    try:
        progs = [Program(p, table) for p in argv[2:]]
    except (OSError, ValueError) as e:
        print(e, file=sys.stderr)
        return 1
    if mode == 'tally':
        tally(progs)
    elif mode == 'summary':
        summary(progs)
    else:
        if len(progs) != 2:
            print('compare takes two PRGs', file=sys.stderr)
            return 2
        compare(progs[0], progs[1])
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
