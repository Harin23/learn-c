#!/usr/bin/env bash
# Verify Part 3 lab starters compile.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LABS="$ROOT/labs/part-03"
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

echo "=== Part 3 toolchain checks ==="
check_cmd gcc
check_cmd make
check_cmd valgrind

echo ""
echo "=== Compile Part 3 lab starters ==="

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

compile() {
	local src="$1"
	local out="$2"
	if gcc -Wall -Wextra -std=c11 -g -o "$TMPDIR/$out" "$src" 2>"$TMPDIR/compile.err"; then
		ok "compiled $(basename "$src")"
	else
		fail "compile failed for $(basename "$src")"
		cat "$TMPDIR/compile.err" >&2
	fi
}

compile "$LABS/m3.2-hash-tables/lab1-hash-function/hash_fn_starter.c" hash_fn
compile "$LABS/m3.4-algorithms/lab1-binary-search/binary_search_starter.c" binary_search
compile "$LABS/m3.4-algorithms/lab2-insertion-sort/insertion_sort_starter.c" insertion_sort
compile "$LABS/m3.5-performance/lab1-timing/timing_starter.c" timing

for dir in m3.1-lists-stacks-queues/lab2-linked-list m3.1-lists-stacks-queues/lab3-stack \
	m3.1-lists-stacks-queues/lab4-queue m3.2-hash-tables/lab3-hash-map \
	m3.3-trees/lab2-bst m3.4-algorithms/lab3-merge-sort; do
	if make -C "$LABS/$dir" clean all >/dev/null 2>&1; then
		ok "$dir builds"
	else
		fail "$dir build failed"
	fi
done

echo ""
echo "=== Summary ==="
echo "Passed: $PASS"
echo "Failed: $FAIL"

if [ "$FAIL" -gt 0 ]; then
	echo "Fix failures above, then re-run this script."
	exit 1
fi

echo "Environment ready for Part 3."
