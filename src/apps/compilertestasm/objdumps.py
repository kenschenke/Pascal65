#!/usr/bin/env python3
#
# Dumps object files (the format is in src/asminc/linker.inc) and checks
# them against the dumps in objdumps/. A set's compile step leaves the
# object files of its objTests (compiletests.s) on its disk image: the
# program's, renamed from zztmp, and each unit's beside its TPU.
#
# usage: objdumps.py check <d81-file> <name>...
#        objdumps.py save <d81-file> <name>...
#        objdumps.py dump <object-file>
#
#   check  fails unless each named file's dump matches objdumps/<name>.txt
#   save   writes each named file's dump to objdumps/<name>.txt (make
#          savesums)
#
# The files are SEQ files, which c1541 reads as "name,s".
#   dump   prints the dump of an object file on the host
#
# A dump leaves out what changes with unrelated code: offsets, lengths and
# the TPU key. It lists the header, the symbols, the imports, the
# libraries, frames and units, then each call the code makes through the
# runtime's call routines, and each JSR to a label, in code order:
#
#   CALL routine [level] [overlay] target
#
# routine is the runtime entry without RT_ (or JSR), level the inline level
# byte of the forms that have one, overlay the import the overlay's number
# is relocated against, and target the routine's import, the symbol at its
# offset, or "local".

import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ASM_INC = os.path.join(HERE, '..', '..', 'asminc', 'asm.inc')
DUMPDIR = os.path.join(HERE, 'objdumps')

LINKADDR_LOW = 1
LINKADDR_BOTH = 3
LINKADDR_IMPORT = 0x80
OBJ_FLAG_OVERLAY = 0x01
OBJ_FLAG_CACHED = 0x02
OC_JSR = 0x20
# The magic, "OB" in PETSCII (the assembler's charmap for 'O' and 'B')
OBJ_MAGIC0 = 0xcf
OBJ_MAGIC1 = 0xc2

# The call routines, and the inline bytes before the address: the level,
# the overlay's number or both
CALLS = {
    'CALLROUTINE': ('level',),
    'CALLROUTINE2': (),
    'CALLLIBROUTINE': ('level',),
    'CALLLIBROUTINE2': (),
    'CALLROUTINEN': ('level',),
    'CALLROUTINE2N': (),
    'CALLLIBROUTINE2N': (),
    'CALLOVLROUTINE': ('level', 'overlay'),
    'CALLOVLROUTINE2': ('overlay',),
    'CALLOVLINIT': ('overlay',),
}


def fail(msg):
    print('objdumps: ' + msg, file=sys.stderr)
    sys.exit(2)


def call_addresses():
    """The address of each call routine's jump table entry, from asm.inc"""
    with open(ASM_INC) as f:
        text = f.read()
    m = re.search(r'^RT_BASE\s*=\s*\$([0-9a-fA-F]+)', text, re.M)
    if not m:
        fail('RT_BASE not found in ' + ASM_INC)
    base = int(m.group(1), 16)
    addrs = {}
    for name in CALLS:
        m = re.search(r'^RT_%s\s*=\s*RT_BASE\s*\+\s*(\d+)' % name, text,
                      re.M)
        if not m:
            fail('RT_%s not found in %s' % (name, ASM_INC))
        addrs[base + int(m.group(1))] = name
    return addrs


def petscii(s):
    """The ASCII of the PETSCII bytes s: PETSCII's lower case letters are
    ASCII's upper case codes, and its upper case are those plus $80"""
    out = []
    for b in s:
        if 0x41 <= b <= 0x5a:
            out.append(chr(b + 0x20))
        elif 0xc1 <= b <= 0xda:
            out.append(chr(b - 0x80))
        else:
            out.append(chr(b))
    return ''.join(out)


class Reader:
    def __init__(self, data):
        self.data = data
        self.pos = 0

    def byte(self):
        if self.pos >= len(self.data):
            raise ValueError('the file ends at %d' % self.pos)
        b = self.data[self.pos]
        self.pos += 1
        return b

    def word(self):
        lo = self.byte()
        return lo | (self.byte() << 8)

    def name(self):
        n = self.byte()
        s = bytes(self.byte() for _ in range(n))
        return petscii(s)


def dump(data, addrs):
    """The dump of the object file in data, as a list of lines"""
    r = Reader(data)
    out = []
    if r.byte() != OBJ_MAGIC0 or r.byte() != OBJ_MAGIC1:
        raise ValueError('not an object file')
    version = r.byte()
    abi = r.byte()
    kind = r.byte()
    flags = r.byte()
    r.word()                    # the key
    r.word()
    features = r.byte()
    mode = r.byte()
    stack = r.word()
    name = r.name()
    slots = r.word()
    code_len = r.word()
    r.word()                    # BSS length

    words = ['OBJ', 'PRG' if kind == 0 else 'UNIT', name,
             'v%d' % version, 'rt%d' % abi]
    if flags & OBJ_FLAG_OVERLAY:
        words.append('OVERLAY')
    if flags & OBJ_FLAG_CACHED:
        words.append('CACHED')
    if flags & ~(OBJ_FLAG_OVERLAY | OBJ_FLAG_CACHED):
        words.append('flags=%02x' % flags)
    out.append(' '.join(words))
    if kind == 0:
        out.append('HDR features=%02x mode=%d stack=%d slots=%d'
                   % (features, mode, stack, slots))

    symbols = {}
    for _ in range(r.word()):
        sym = r.name()
        offset = r.word()
        r.byte()                # flags
        symbols.setdefault(offset, sym)
        out.append('SYM ' + sym)

    imports = [r.name() for _ in range(r.word())]
    for imp in imports:
        out.append('IMP ' + imp)

    for _ in range(r.byte()):
        lib = r.name()
        count = r.word()
        kinds = ''.join('RV'[r.byte() - 1] for _ in range(count))
        out.append('LIB %s %s' % (lib, kinds))
    for _ in range(r.byte()):
        frame = r.name()
        out.append('FRM %s %d' % (frame, r.word()))
    for _ in range(r.byte()):
        out.append('UNT ' + r.name())

    relocs = {}
    for _ in range(r.word()):
        offset = r.word()
        rkind = r.byte()
        target = r.word()
        relocs[offset] = (rkind, target)

    code = data[r.pos:]
    if len(code) != code_len:
        raise ValueError('the code is %d bytes, the header says %d'
                         % (len(code), code_len))

    def target_name(offset, kind):
        """The name of the target of the relocation at offset, which must
        be of the kind given"""
        if offset not in relocs:
            return '?none'
        rkind, target = relocs[offset]
        if rkind & ~LINKADDR_IMPORT != kind:
            return '?kind%02x' % rkind
        if rkind & LINKADDR_IMPORT:
            return imports[target] if target < len(imports) else '?import'
        return symbols.get(target, 'local')

    def call_at(jsr):
        """The call routine of the JSR at offset jsr, or None"""
        if jsr < 0 or code[jsr] != OC_JSR:
            return None
        return addrs.get(code[jsr + 1] | (code[jsr + 2] << 8))

    # Each relocation of an address: a call routine's, or a JSR's
    for offset in sorted(relocs):
        if relocs[offset][0] & ~LINKADDR_IMPORT != LINKADDR_BOTH:
            continue
        line = None
        for routine, inline in CALLS.items():
            jsr = offset - 3 - len(inline)
            if call_at(jsr) != routine:
                continue
            words = ['CALL', routine]
            for i, what in enumerate(inline):
                at = jsr + 3 + i
                if what == 'level':
                    words.append('%d' % code[at])
                else:
                    words.append(target_name(at, LINKADDR_LOW))
            words.append(target_name(offset, LINKADDR_BOTH))
            line = ' '.join(words)
            break
        if line is None and offset >= 1 and code[offset - 1] == OC_JSR:
            line = 'CALL JSR ' + target_name(offset, LINKADDR_BOTH)
        if line is not None:
            out.append(line)
    return out


def dump_from_d81(d81, name, addrs):
    """The dump of the file name on the disk image d81, or None if it isn't
    there. c1541 can't open a Linux path, so it runs in the image's
    directory and copies the file there."""
    d81 = os.path.abspath(d81)
    where = os.path.dirname(d81)
    tmp = os.path.join(where, 'objdump.tmp')
    if os.path.exists(tmp):
        os.remove(tmp)
    subprocess.run(['c1541', os.path.basename(d81), '-read', name + ',s',
                    'objdump.tmp'], cwd=where, stdout=subprocess.DEVNULL,
                   stderr=subprocess.DEVNULL)
    if not os.path.exists(tmp):
        return None
    try:
        with open(tmp, 'rb') as f:
            return dump(f.read(), addrs)
    finally:
        os.remove(tmp)


def main(argv):
    if len(argv) < 3:
        fail('usage: objdumps.py check|save <d81-file> <name>... | '
             'dump <object-file>')
    mode = argv[1]
    addrs = call_addresses()

    if mode == 'dump':
        with open(argv[2], 'rb') as f:
            print('\n'.join(dump(f.read(), addrs)))
        return 0

    if mode not in ('check', 'save'):
        fail('unknown mode ' + mode)
    d81 = argv[2]
    names = argv[3:]
    if mode == 'check':
        print('=== Checking object dumps')
    failed = False
    for name in names:
        try:
            lines = dump_from_d81(d81, name, addrs)
        except ValueError as e:
            print('%s: %s' % (name, e))
            failed = True
            continue
        if lines is None:
            print('%s: not on %s' % (name, d81))
            failed = True
            continue
        expected_file = os.path.join(DUMPDIR, name + '.txt')
        if mode == 'save':
            os.makedirs(DUMPDIR, exist_ok=True)
            with open(expected_file, 'w', newline='\r\n') as f:
                f.write('\n'.join(lines) + '\n')
            continue
        try:
            with open(expected_file) as f:
                expected = f.read().replace('\r', '').splitlines()
        except FileNotFoundError:
            print('%s: no dump recorded (make savesums)' % name)
            failed = True
            continue
        if lines != expected:
            print('%s: the dump differs from %s:' % (name, expected_file))
            for line in lines:
                print('   ' + line)
            failed = True

    if mode == 'save':
        print('objdumps: saved %d dumps to %s' % (len(names), DUMPDIR))
        return 0
    print('objdumps: ' + ('FAIL' if failed else 'PASS'))
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
