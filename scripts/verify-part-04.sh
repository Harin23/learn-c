#!/usr/bin/env bash
# Verify Part 4 lab starters compile.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LABS="$ROOT/labs/part-04"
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

echo "=== Part 4 toolchain checks ==="
check_cmd gcc
check_cmd make

echo ""
echo "=== Compile Part 4 lab starters ==="

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT

compile() {
	local extra="${3:-}"
	if gcc -Wall -Wextra -std=c11 -g $extra -o "$TMPDIR/$2" "$1" 2>"$TMPDIR/compile.err"; then
		ok "compiled $(basename "$1")"
	else
		fail "compile failed for $(basename "$1")"
		cat "$TMPDIR/compile.err" >&2
	fi
}

compile "$LABS/m4.1-file-io/lab1-posix-copy/copy_starter.c" copy
compile "$LABS/m4.1-file-io/lab2-directory-listing/listdir_starter.c" listdir
compile "$LABS/m4.1-file-io/project20-log-parser/log_parse_starter.c" log_parse
compile "$LABS/m4.2-processes-signals/lab1-proc-self/proc_self_starter.c" proc_self
compile "$LABS/m4.2-processes-signals/lab2-proc-stat/proc_stat_starter.c" proc_stat
compile "$LABS/m4.2-processes-signals/lab3-sigint/signal_starter.c" signal
compile "$LABS/m4.3-threads/lab1-pthread-hello/pthread_hello_starter.c" pthread_hello "-pthread"
compile "$LABS/m4.3-threads/lab2-race-condition/pthread_counter_starter.c" pthread_counter "-pthread"
compile "$LABS/m4.3-threads/project24-text-editor/termios_starter.c" termios
compile "$LABS/m4.4-ipc/lab1-pipe/pipe_starter.c" pipe

if make -C "$LABS/m4.4-ipc/lab2-shared-memory" clean all >/dev/null 2>&1; then
	ok "lab2-shared-memory builds"
else
	fail "lab2-shared-memory build failed"
fi

echo ""
echo "=== Summary ==="
echo "Passed: $PASS"
echo "Failed: $FAIL"

if [ "$FAIL" -gt 0 ]; then
	echo "Fix failures above, then re-run this script."
	exit 1
fi

echo "Environment ready for Part 4."
