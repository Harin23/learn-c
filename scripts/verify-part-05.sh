#!/usr/bin/env bash
# Verify Part 5 lab starters compile.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LABS="$ROOT/labs/part-05"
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
		fail "$1 not found (optional: sudo apt install $2)"
	fi
}

echo "=== Part 5 toolchain checks ==="
check_cmd gcc ""
check_cmd make ""
check_cmd strace strace

echo ""
echo "=== Compile Part 5 lab starters ==="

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

compile "$LABS/m5.1-syscalls/lab3-errno/errno_starter.c" errno
compile "$LABS/m5.2-fork-exec/lab1-fork/fork_starter.c" fork
compile "$LABS/m5.2-fork-exec/lab2-exec/exec_starter.c" exec
compile "$LABS/m5.3-pipes/lab1-pipe-fork/pipe_fork_starter.c" pipe_fork
compile "$LABS/m5.3-pipes/lab2-dup2/dup2_starter.c" dup2
compile "$LABS/m5.4-pthreads-advanced/lab1-condvar/condvar_starter.c" condvar "-pthread"
compile "$LABS/m5.5-networking/lab1-echo-server/echo_server_starter.c" echo_server
compile "$LABS/m5.5-networking/lab2-echo-client/echo_client_starter.c" echo_client
compile "$LABS/m5.5-networking/lab3-http/http_parse_starter.c" http_parse
compile "$LABS/m5.6-event-driven/lab1-select/select_starter.c" select
compile "$LABS/m5.6-event-driven/lab2-inotify/inotify_starter.c" inotify

if make -C "$LABS/m5.4-pthreads-advanced/lab3-thread-pool" clean all >/dev/null 2>&1; then
	ok "lab3-thread-pool builds"
else
	fail "lab3-thread-pool build failed"
fi

echo ""
echo "=== Summary ==="
echo "Passed: $PASS"
echo "Failed: $FAIL"

if [ "$FAIL" -gt 0 ]; then
	echo "Fix failures above, then re-run this script."
	exit 1
fi

echo "Environment ready for Part 5."
