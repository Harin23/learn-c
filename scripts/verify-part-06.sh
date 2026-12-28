#!/usr/bin/env bash
# Verify Part 6 lab starters compile.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LABS="$ROOT/labs/part-06"
PASS=0
FAIL=0

ok() {
	echo "OK: $1"
	PASS=$((PASS + 1))
}

fail() {
	echo "FAIL: $1" >&2
	FAIL=$((FAIL + 1))
}

check_cmd() {
	if command -v "$1" >/dev/null 2>&1; then
		ok "$1 found"
	else
		fail "$1 not found"
	fi
}

echo "=== Part 6 toolchain checks ==="
check_cmd gcc
check_cmd objdump

echo ""
echo "=== Compile Part 6 lab starters ==="

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

compile() {
	if gcc -Wall -Wextra -std=c11 -g -o "$TMPDIR/$2" "$1" 2>"$TMPDIR/compile.err"; then
		ok "compiled $(basename "$1")"
	else
		fail "compile failed for $(basename "$1")"
		cat "$TMPDIR/compile.err" >&2
	fi
}

compile "$LABS/m6.1-cpu-architecture/lab1-assembly/hello.c" hello
compile "$LABS/m6.1-cpu-architecture/lab3-gdb-disassemble/add_regs.c" add_regs
compile "$LABS/m6.2-virtual-memory/lab1-page-size/pagesize_starter.c" pagesize
compile "$LABS/m6.2-virtual-memory/lab2-maps-parser/maps_parser_starter.c" maps_parser
compile "$LABS/m6.2-virtual-memory/lab3-mmap/mmap_touch_starter.c" mmap_touch
compile "$LABS/m6.3-scheduling/lab3-fcfs-simulator/sched_fcfs_starter.c" sched_fcfs
compile "$LABS/m6.4-filesystems/project37-inode-lab/fstat_starter.c" fstat
compile "$LABS/m6.5-caches-interrupts/lab1-cache-matrix/cache_matrix_starter.c" cache_matrix

if bash "$LABS/m6.4-filesystems/lab1-stat-compare/stat_compare_starter.sh" >/dev/null 2>&1; then
	ok "stat_compare_starter.sh runs"
else
	fail "stat_compare_starter.sh failed"
fi

echo ""
echo "=== Summary ==="
echo "Passed: $PASS"
echo "Failed: $FAIL"

if [ "$FAIL" -gt 0 ]; then
	echo "Fix failures above, then re-run this script."
	exit 1
fi

echo "Environment ready for Part 6."
