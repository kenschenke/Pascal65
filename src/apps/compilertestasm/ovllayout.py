#!/usr/bin/env python3
#
# Checks the layout of a linked program with overlay units
# (plans/overlays.md Phase 3, src/asminc/rtlayout.inc). Set 1's linkTests
# (compiletests.s) link ovlcall, which leaves on the disk image:
#
#   ovlcall        the PRG
#   ovlcall.ovl    the overlay file
#   ovlcall.pob    the program's object file, kept by its objTests
#   <unit>.obj     each unit's object file
#
# usage: ovllayout.py <d81-file> <program>
#
# From the object files it works out where the linker must put each
# module: the resident ones after the program header's JMP target, in the
# units' order, then the runtime's BSS, the overlay table and its stub,
# the overlay manager at the next page, and the window at the page after
# the manager's variables, where every overlay unit is linked. It then
# checks:
#
#   - the table follows the runtime's BSS: the overlay count, the window,
#     the cache's length, the overlay file's name, and each overlay's
#     offset and length, back to back in the units' order, then the stub
#     that calls the runtime's first call and the overlay manager (the
#     header's "rtinit"), and zeros to the manager's page, where the PRG
#     ends with the manager's code
#   - the overlay file has a load address of $0000 and holds each
#     overlay's code and BSS at its offset
#   - each module's code is its object's, with each relocation patched:
#     a local one to the module's address plus its target, a unit's entry
#     ("name.N") to its address, an overlay's number ("name.ovl"), the
#     heap's bottom ("heapbottom", the window's end) and the runtime's
#     first call ("rtinit", the stub). Other imports
#     (library slots, frames, linker symbols) aren't checked.

import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
RTBSS_S = os.path.join(HERE, '..', '..', 'overlays', 'linkerasm', 'src',
                       'runtimeBss.s')
RTLAYOUT_INC = os.path.join(HERE, '..', '..', 'asminc', 'rtlayout.inc')
OVLMGR_INC = os.path.join(HERE, '..', '..', 'overlays', 'linkerasm', 'src',
                          'ovlmgr.inc')
ASM_INC = os.path.join(HERE, '..', '..', 'asminc', 'asm.inc')

LINK_CODE_BASE = 0x2001
STUB_JMP_OPERAND = 19       # the JMP to the program, after the load address
LINKADDR_LOW = 1
LINKADDR_HIGH = 2
LINKADDR_BOTH = 3
LINKADDR_FRAME = 4
LINKADDR_IMPORT = 0x80
OBJ_FLAG_OVERLAY = 0x01
RT_MODE_STATIC = 1
OC_JSR = 0x20
OC_LDA_IMMEDIATE = 0xa9
OC_LDX_IMMEDIATE = 0xa2
OC_JMP = 0x4c


def fail(msg):
    print('ovllayout: ' + msg)
    print('ovllayout: FAIL')
    sys.exit(1)


def constants(path, names):
    """The values of the named NAME = number constants in an assembler
    file (decimal or $hex)"""
    with open(path) as f:
        text = f.read()
    values = {}
    for name in names:
        m = re.search(r'^%s\s*=\s*(\$[0-9a-fA-F]+|\d+)' % name, text, re.M)
        if not m:
            fail('%s not found in %s' % (name, path))
        v = m.group(1)
        values[name] = int(v[1:], 16) if v[0] == '$' else int(v)
    return values


def rtbss_len():
    """The runtime's BSS's length (RTBSS_LEN in runtimeBss.s)"""
    c = constants(RTBSS_S, ['ZPINTBUF_LEN', 'ZPBACKUP_LEN',
                            'TENSTABLE_LEN', 'INPUTBUF_LEN',
                            'HEAPBOTTOM_LEN'])
    return sum(c.values())


def to_petscii(s):
    """The PETSCII bytes of the ASCII name s, as the assembler writes it"""
    out = bytearray()
    for ch in s:
        b = ord(ch)
        if 0x61 <= b <= 0x7a:
            b -= 0x20
        out.append(b)
    return bytes(out)


def petscii(s):
    out = []
    for b in s:
        if 0x41 <= b <= 0x5a:
            out.append(chr(b + 0x20))
        elif 0xc1 <= b <= 0xda:
            out.append(chr(b - 0x80))
        else:
            out.append(chr(b))
    return ''.join(out)


def read_d81(d81, name):
    """The bytes of the file name (with ",s" for a SEQ file) on the disk
    image, or None. c1541 can't open a Linux path, so it runs in the
    image's directory."""
    d81 = os.path.abspath(d81)
    where = os.path.dirname(d81)
    tmp = os.path.join(where, 'ovllayout.tmp')
    if os.path.exists(tmp):
        os.remove(tmp)
    subprocess.run(['c1541', os.path.basename(d81), '-read', name,
                    'ovllayout.tmp'], cwd=where, stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL)
    if not os.path.exists(tmp):
        return None
    try:
        with open(tmp, 'rb') as f:
            return f.read()
    finally:
        os.remove(tmp)


class Module:
    """An object file (src/asminc/linker.inc)"""

    def __init__(self, data):
        self.data = data
        self.pos = 0
        self.byte()                 # the magic and versions
        self.byte()
        self.byte()
        self.byte()
        self.kind = self.byte()
        self.flags = self.byte()
        self.word()                 # the key
        self.word()
        self.byte()                 # features
        self.mode = self.byte()
        self.word()                 # stack size
        self.name = self.name_()
        self.word()                 # global slots
        self.code_len = self.word()
        self.bss_len = self.word()
        self.symbols = {}
        for _ in range(self.word()):
            sym = self.name_()
            self.symbols[sym] = self.word()
            self.byte()
        self.imports = [self.name_() for _ in range(self.word())]
        for _ in range(self.byte()):     # libraries
            self.name_()
            for _ in range(self.word()):
                self.byte()
        for _ in range(self.byte()):     # frames
            self.name_()
            self.word()
        self.units = [self.name_() for _ in range(self.byte())]
        self.relocs = []
        for _ in range(self.word()):
            offset = self.word()
            kind = self.byte()
            target = self.word()
            self.relocs.append((offset, kind, target))
        self.code = data[self.pos:]
        if len(self.code) != self.code_len:
            raise ValueError('%s: the code is %d bytes, the header says %d'
                             % (self.name, len(self.code), self.code_len))
        self.overlay = self.kind == 1 and bool(self.flags & OBJ_FLAG_OVERLAY)
        self.base = None

    def byte(self):
        b = self.data[self.pos]
        self.pos += 1
        return b

    def word(self):
        lo = self.byte()
        return lo | (self.byte() << 8)

    def name_(self):
        n = self.byte()
        s = self.data[self.pos:self.pos + n]
        self.pos += n
        return petscii(s)

    def length(self):
        return self.code_len + self.bss_len


def check_module(mod, image, where, symbols, errors):
    """Checks mod's code and BSS at image[where:], linked at mod.base, with
    the addresses in symbols"""
    got = image[where:where + mod.length()]
    if len(got) != mod.length():
        errors.append('%s: %d bytes, not %d'
                      % (mod.name, len(got), mod.length()))
        return
    patched = set()
    for offset, kind, target in mod.relocs:
        base_kind = kind & ~LINKADDR_IMPORT
        if base_kind == LINKADDR_FRAME:
            patched.add(offset)
            continue
        size = 2 if base_kind == LINKADDR_BOTH else 1
        patched.update(range(offset, offset + size))
        if kind & LINKADDR_IMPORT:
            name = mod.imports[target]
            if name not in symbols:
                continue            # a library slot or linker symbol
            addr = symbols[name]
        else:
            name = 'local %04x' % target
            addr = mod.base + target
        if base_kind == LINKADDR_LOW:
            want = bytes([addr & 0xff])
        elif base_kind == LINKADDR_HIGH:
            want = bytes([addr >> 8])
        else:
            want = bytes([addr & 0xff, addr >> 8])
        if got[offset:offset + size] != want:
            errors.append('%s+%04x (%s): %s, not %s'
                          % (mod.name, offset, name,
                             got[offset:offset + size].hex(), want.hex()))
    for i in range(mod.code_len):
        if i not in patched and got[i] != mod.code[i]:
            errors.append('%s+%04x: %02x, not the object\'s %02x'
                          % (mod.name, i, got[i], mod.code[i]))
            break
    if any(got[mod.code_len:]):
        errors.append('%s: its BSS isn\'t zeros' % mod.name)


def main(argv):
    if len(argv) != 3:
        print('usage: ovllayout.py <d81-file> <program>', file=sys.stderr)
        return 2
    d81, prog = argv[1], argv[2]
    print('=== Checking the overlay layout of ' + prog)
    lay = constants(RTLAYOUT_INC, ['OVLTAB_NAME', 'OVLTAB_NAME_LEN',
                                   'OVLENT_SIZE', 'OVL_CACHE_SIZE',
                                   'OVL_STUB_SIZE'])
    asm = constants(ASM_INC, ['RT_BASE', 'RT_JMPTBL_SIZE'])
    rt_init = asm['RT_BASE'] + 75           # RT_RUNTIMEERRORINIT
    # The manager's variables: 10 bytes, the file's name and ",p,r", the
    # return stack, 3 bytes and the thunks (mgrEnd to mgrBssEnd in
    # ovlmgr.inc)
    mc = constants(OVLMGR_INC, ['OVL_STACK_DEPTH', 'OVL_THUNKS',
                                'OVL_THUNK_SIZE'])
    mgr_bss = (10 + lay['OVLTAB_NAME_LEN'] + 4 + 3 * mc['OVL_STACK_DEPTH']
               + 3 + mc['OVL_THUNKS'] * mc['OVL_THUNK_SIZE'])
    loader = asm['RT_BASE'] + asm['RT_JMPTBL_SIZE']     # LOADER_ADDR
    # OVLTAB_ENTRIES = OVLTAB_NAME + OVLTAB_NAME_LEN
    lay['OVLTAB_ENTRIES'] = lay['OVLTAB_NAME'] + lay['OVLTAB_NAME_LEN']

    def need(name):
        data = read_d81(d81, name)
        if data is None:
            fail('%s is not on %s' % (name, d81))
        return data

    try:
        program = Module(need(prog + '.pob,s'))
        units = [Module(need(u + '.obj,s')) for u in program.units]
    except (ValueError, IndexError) as e:
        fail('a bad object file: %s' % e)
    prg = need(prog)
    ovl = need(prog + '.ovl')
    overlays = [u for u in units if u.overlay]
    if not overlays:
        fail('%s has no overlay units' % prog)
    if prg[0] | (prg[1] << 8) != LINK_CODE_BASE:
        fail('the PRG doesn\'t load at $%04x' % LINK_CODE_BASE)

    def at(addr):
        """The PRG's file offset of the address"""
        return addr - LINK_CODE_BASE + 2

    # The resident modules, from the program's address
    addr = prg[STUB_JMP_OPERAND] | (prg[STUB_JMP_OPERAND + 1] << 8)
    for mod in [program] + units:
        if not mod.overlay:
            mod.base = addr
            addr += mod.length()
    table = addr + rtbss_len()
    stub = table + lay['OVLTAB_ENTRIES'] + lay['OVLENT_SIZE'] * len(overlays)
    stub_end = stub + lay['OVL_STUB_SIZE']
    mgr = (stub_end + 0xff) & ~0xff
    prg_end = LINK_CODE_BASE + len(prg) - 2
    if prg_end <= mgr:
        fail('the PRG ends at $%04x, before the manager at $%04x'
             % (prg_end, mgr))
    window = (prg_end + mgr_bss + 0xff) & ~0xff
    win_size = max(u.length() for u in overlays)
    for u in overlays:
        u.base = window

    # The table
    errors = []
    t = prg[at(table):]
    cache = sum(u.length() for u in overlays)
    if t[0] != len(overlays):
        errors.append('the table counts %d overlays, not %d'
                      % (t[0], len(overlays)))
    if t[1] | (t[2] << 8) != window:
        errors.append('the window is $%04x, not $%04x'
                      % (t[1] | (t[2] << 8), window))
    if t[3] | (t[4] << 8) != cache:
        errors.append('the cache holds %d bytes, not %d'
                      % (t[3] | (t[4] << 8), cache))
    name = to_petscii(prog + '.ovl')
    name = name + bytes(lay['OVLTAB_NAME_LEN'] - len(name))
    if t[5:5 + lay['OVLTAB_NAME_LEN']] != name:
        errors.append('the table names %r, not %r'
                      % (t[5:5 + lay['OVLTAB_NAME_LEN']], name))
    offset = 0
    offsets = []
    for i, u in enumerate(overlays):
        e = lay['OVLTAB_ENTRIES'] + i * lay['OVLENT_SIZE']
        got = (t[e] | (t[e + 1] << 8), t[e + 2] | (t[e + 3] << 8))
        if got != (offset, u.length()):
            errors.append('overlay %d (%s): offset %d, length %d, not %d, %d'
                          % (i + 1, u.name, got[0], got[1], offset,
                             u.length()))
        offsets.append(offset)
        offset += u.length()
    if cache > lay['OVL_CACHE_SIZE']:
        errors.append('the overlays are larger than the cache')

    # The stub
    first = rt_init if program.mode == RT_MODE_STATIC else loader
    want = bytes([OC_JSR, first & 0xff, first >> 8,
                  OC_LDA_IMMEDIATE, table & 0xff,
                  OC_LDX_IMMEDIATE, table >> 8,
                  OC_JMP, mgr & 0xff, mgr >> 8])
    got = prg[at(stub):at(stub_end)]
    if got != want:
        errors.append('the stub is %s, not %s' % (got.hex(), want.hex()))
    if any(prg[at(stub_end):at(mgr)]):
        errors.append('the bytes before the manager are not zeros')

    # The overlay file
    if ovl[0:2] != b'\0\0':
        errors.append('the overlay file loads at $%04x, not $0000'
                      % (ovl[0] | (ovl[1] << 8)))
    if len(ovl) - 2 != cache:
        errors.append('the overlay file holds %d bytes, not %d'
                      % (len(ovl) - 2, cache))

    # The symbols the modules' relocations can be checked against
    symbols = {'heapbottom': window + win_size, 'rtinit': stub}
    for i, u in enumerate(overlays):
        symbols[u.name + '.ovl'] = i + 1
    for u in units:
        for sym, off in u.symbols.items():
            symbols[sym] = u.base + off

    # Each module's code
    for mod in [program] + units:
        if mod.overlay:
            check_module(mod, ovl, 2 + offsets[overlays.index(mod)],
                         symbols, errors)
        else:
            check_module(mod, prg, at(mod.base), symbols, errors)

    for e in errors:
        print(e)
    if errors:
        print('ovllayout: FAIL')
        return 1
    print('%s: window $%04x-$%04x, %d overlays, %d bytes'
          % (prog, window, window + win_size - 1, len(overlays), cache))
    print('ovllayout: PASS')
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
