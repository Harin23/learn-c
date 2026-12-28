# Notes — Off-by-One Bugs

Background for [this lab](README.md). The program you break is yours to write. The examples here (`sum.c`, `squares.c`) are only for showing the tools.

Every example and output below was compiled and run with GCC 15.2 and GDB 17.1 on 2026-12-27. Addresses will differ on your machine.

---

## 1. What an off-by-one is

An array of `N` elements has valid indexes `0` to `N - 1`. Off-by-one bugs come from mixing up "count" and "last index":

| Wrong | Right | What goes wrong |
|---|---|---|
| `for (i = 0; i <= n; i++)` | `i < n` | touches `a[n]`, one past the end |
| `for (i = 1; i < n; i++)` | `i = 0` | skips `a[0]` |
| `a[n] = '\0'` with `char a[n]` | `a[n - 1]` | terminator written past the end |
| `strncpy(dst, src, sizeof dst)` | `sizeof dst - 1` + set the last byte | no room left for `'\0'` (CSV lab) |
| `last = a[count]` | `a[count - 1]` | reads one past the last item |

**C doesn't check array bounds.** `a[5]` on a 5-element array just computes "the address of `a` plus 5 × the element size" and reads or writes there. Whatever happens to be in that memory gets read or overwritten.

## 2. The dangerous part: it can look correct

```c
#define N 5

static int sum(const int *a, int n)
{
	int total = 0;
	for (int i = 0; i <= n; i++)      /* off-by-one */
		total += a[i];
	return total;
}

int main(void)
{
	int a[N] = { 1, 2, 3, 4, 5 };
	printf("sum = %d (expected 15)\n", sum(a, N));
	return 0;
}
```

Built with `-std=c11 -Wall -Wextra -g -O0`: **no warnings**. Ran it 3 times:

```
sum = 15 (expected 15)
sum = 15 (expected 15)
sum = 15 (expected 15)
```

Correct output, but the loop read `a[5]`, which doesn't exist. It happened to hold `0` on this run. A different compiler, flag or neighbouring variable could put any value there. **Passing tests don't prove there's no out-of-bounds access.** That's why you need the tools below.

The same mistake on a **write** (`squares.c`: `int sq[5]` filled with `for (i = 0; i <= N; i++) sq[i] = i*i;`) also ran without a crash, and a neighbouring variable `limit` still printed `100`. The write landed somewhere else on the stack. What it hits depends on how the compiler laid out memory. Sometimes it's a variable you care about, sometimes the function's return address (crash on return).

## 3. Proving it with GDB

You know (or suspect) the loop in `sum`. Stop **only** on the suspicious iteration:

```
(gdb) break 9 if i == n
(gdb) run
Breakpoint 1, sum (a=0x7fffffffcb50, n=5) at sum.c:9
9			total += a[i];
(gdb) print i
$1 = 5
(gdb) print n
$2 = 5
(gdb) print a[i]
$3 = 0                      ← GDB will happily read it too, no bounds check
(gdb) bt
#0  sum (a=0x7fffffffcb50, n=5) at sum.c:9
#1  0x0000555555555201 in main () at sum.c:16
(gdb) up
#1  ... in main () at sum.c:16
(gdb) print a
$4 = {1, 2, 3, 4, 5}        ← in main it's a real array: GDB shows exactly 5 elements
```

What each command proved:

- **`print i` / `print n`**: the loop body ran with `i == n`, which is one past the last valid index. That's the bug, proved with values instead of guessed.
- **`bt`**: the bad access is in `sum`, called from `main` at line 16. In a bigger program this tells you *which* call passed the array and size.
- **`up` + `print a`**: in the caller, GDB knows the real array type and shows its true length (5). Compare that with the `i` you saw.

If the breakpoint is **never hit**, your condition can't happen: the loop never reaches `i == n`. That's useful information too.

Finding the line when you *don't* know where to look: if it crashes, `run` and then `bt` (see the [GDB notes](../lab1-buggy-calc/notes.md#6-finding-a-crash-run-then-bt)). If it's silent, use ASan (next section) to get the line, then GDB to understand it.

## 4. AddressSanitizer names the line for you

```bash
gcc -std=c11 -g -fsanitize=address -o sum_asan sum.c && ./sum_asan
```

```
==39==ERROR: AddressSanitizer: stack-buffer-overflow on address 0x7419751f0034 ...
READ of size 4 at 0x7419751f0034 thread T0
    #0 ... in sum .../sum.c:9
    #1 ... in main .../sum.c:16
```

For the write version (`squares.c`) it also says which variable was overrun:

```
WRITE of size 4 at ... thread T0
    #0 ... in main .../squares.c:11
  This frame has 1 object(s):
    [32, 52) 'sq' (line 8) <== Memory access at offset 52 overflows this variable
```

How to read `[32, 52)`: `sq` occupies bytes 32 to 51 of the stack frame (5 ints × 4 bytes = 20 bytes). The access at offset 52 is the first byte after it, so it's exactly one element too far. ASan turns a silent bug into a crash with a line number. Use it on every lab from now on.

GDB vs ASan: ASan finds *where* memory went bad. GDB lets you stop there and ask *why*: which values, which caller.

## 5. Will the compiler warn?

`squares.c`, same code, two builds (ran):

- `-O0 -Wall -Wextra`: **no warning**
- `-O2 -Wall -Wextra`:
  ```
  warning: iteration 5 invokes undefined behavior [-Waggressive-loop-optimizations]
  warning: array subscript 5 is above array bounds of 'int[5]' [-Warray-bounds=]
  ```

The optimizer analyzes the loop more deeply, so it sees the bad index. It's worth occasionally building with `-O2 -Wall -Wextra` just to collect warnings, then debugging at `-O0`. Don't rely on it, though: once the array goes through a function parameter (like `sum`'s `a`), the compiler often can't see the size at all.

## 6. Prevention habits

- Loop with `i < n`, where `n` is the **count**. Seeing `<=` in an array loop should make you stop and check.
- Pass the size along with the array: `sum(a, N)`, never a size the callee has to guess.
- Inside the function where the array is declared, `sizeof a / sizeof a[0]` gives the count (that's what `print sizeof(sq)/sizeof(sq[0])` showed in GDB: `5`). It does **not** work on a pointer parameter.
- Test the edges: empty array (`n = 0`), one element, exactly full.
