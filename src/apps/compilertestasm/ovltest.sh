#!/bin/sh
#
# Tests the overlay manager's errors (ovlmgr.inc in linkerasm) with
# ovlfail and ovlirq, which a set compiled (sets 1 and 6: dynamic and
# static).
#
# usage: ovltest.sh <d81-file> <abi-version>
#
# Each program is run from a disk of its own, with runtimeN (which a
# static program doesn't read):
#
#   1. ovlfail without ovlfail.ovl, with it one byte short and with a
#      byte too many. Each time the manager must print "overlay" and the
#      runtime's "file i/o failed", and return to BASIC.
#   2. ovlfail with the right ovlfail.ovl. Its recursion across overlay
#      units goes past the manager's return stack, so it must print
#      "overlay" and "stack overflow", and return to BASIC.
#   3. ovlirq, whose raster callback is an overlay routine's thunk. The
#      thunk runs in an interrupt, so it must print "overlay" and
#      "unimplemented runtime feature", and return to BASIC.
#
# Environment:
#   XMEGA65      emulator command            (default: xmega65)
#   TEST_TIMEOUT seconds before giving up    (default: 120)

D81=$1
ABI=$2
EMU=${XMEGA65:-xmega65}
LIMIT=${TEST_TIMEOUT:-120}

if [ -z "$D81" ] || [ -z "$ABI" ]; then
    echo "usage: $0 <d81-file> <abi-version>" >&2
    exit 2
fi

# The Windows tools can't open a Linux path, so work in the disk's directory
# with relative names
cd "$(dirname "$D81")" || exit 1
D81=$(basename "$D81")
NAME=${D81%.d81}
RT=runtime$ABI
FAILED=0

echo "=== Running ovltest ($NAME)"

fail() {
    echo "ovltest: FAIL ($1)"
    FAILED=1
}

PRG=$NAME-ovlfail.prg
OVL=$NAME-ovlfail.ovl
IRQPRG=$NAME-ovlirq.prg
IRQOVL=$NAME-ovlirq.ovl
RTF=$NAME-$RT.prg
rm -f "$PRG" "$OVL" "$IRQPRG" "$IRQOVL" "$RTF"
c1541 "$D81" -read ovlfail "$PRG" >/dev/null 2>&1
c1541 "$D81" -read ovlfail.ovl "$OVL" >/dev/null 2>&1
c1541 "$D81" -read ovlirq "$IRQPRG" >/dev/null 2>&1
c1541 "$D81" -read ovlirq.ovl "$IRQOVL" >/dev/null 2>&1
c1541 "$D81" -read "$RT" "$RTF" >/dev/null 2>&1
if [ ! -s "$PRG" ] || [ ! -s "$OVL" ] || [ ! -s "$IRQPRG" ] || \
   [ ! -s "$IRQOVL" ] || [ ! -s "$RTF" ]; then
    fail "ovlfail, ovlirq, their overlay files or $RT is not on $D81"
    exit 1
fi

# The overlay file one byte short and one byte long
SHORT=$NAME-short.ovl
LONG=$NAME-long.ovl
head -c -1 "$OVL" > "$SHORT"
{ cat "$OVL"; printf '\000'; } > "$LONG"

# usage: run <case> <program> <PRG file> <overlay file, or "">
#            <text it must print>
run() {
    DISK=$NAME-ovl-$1.d81
    SCREEN=$NAME-ovl-$1.screen
    rm -f "$DISK" "$SCREEN"
    c1541 -format "ovltest,8a" d81 "$DISK" >/dev/null 2>&1
    c1541 "$DISK" -write "$RTF" "$RT,prg" >/dev/null 2>&1
    if [ -n "$4" ]; then
        c1541 "$DISK" -write "$4" "$2.ovl,prg" >/dev/null 2>&1
    fi
    timeout "$LIMIT" "$EMU" -besure -headless -sleepless -testing \
        -prg "$3" -prgexit -8 "$DISK" -dumpscreen "$SCREEN" \
        >/dev/null 2>&1
    STATUS=$?
    TEXT=$(sed 's/[{}]//g' "$SCREEN" 2>/dev/null | tr 'a-z' 'A-Z')
    if [ "$STATUS" -eq 124 ]; then
        fail "$1: timed out after ${LIMIT}s"
    elif ! echo "$TEXT" | grep -q "OVERLAY"; then
        fail "$1: no \"OVERLAY\""
    elif ! echo "$TEXT" | grep -q "$5"; then
        fail "$1: no \"$5\""
    elif echo "$TEXT" | grep -q "SHOULD NOT GET HERE"; then
        fail "$1: the program went on"
    elif ! echo "$TEXT" | sed -n "\|$5|,\$p" | grep -q '^READY\.'; then
        fail "$1: didn't return to BASIC"
    else
        rm -f "$DISK" "$SCREEN"
        return
    fi
    echo "--- final screen ---"
    sed 's/[{}]//g' "$SCREEN" 2>/dev/null
    echo "--------------------"
}

run missing ovlfail "$PRG" "" "FILE I/O FAILED"
run short ovlfail "$PRG" "$SHORT" "FILE I/O FAILED"
run long ovlfail "$PRG" "$LONG" "FILE I/O FAILED"
run deep ovlfail "$PRG" "$OVL" "STACK OVERFLOW"
run irq ovlirq "$IRQPRG" "$IRQOVL" "UNIMPLEMENTED RUNTIME FEATURE"

rm -f "$PRG" "$OVL" "$IRQPRG" "$IRQOVL" "$RTF" "$SHORT" "$LONG"
if [ "$FAILED" -eq 0 ]; then
    echo "ovltest: PASS"
    exit 0
fi
exit 1
