# Notes — Lab 1.5.1: Debugging with GDB

Background for [the buggy calculator lab](README.md). The examples use a separate small program (`temps.c`, below), not `calc.c`, so the calculator's bugs are still yours to find. Don't open `BUGS.md` until you're done.

Every command and output below was run with GCC 15.2 and GDB 17.1 on 2026-12-27. Addresses (`0x7fff...`) will differ on your machine.

---

## 1. Why `-g` and `-O0`

- **`-g`** puts debug info in the binary: line numbers, variable names, types. Without it, GDB can show only addresses and assembly. The calculator's `Makefile` already has `-g`.
- **`-O0`** (no optimization, GCC's default) keeps the machine code close to your source. With `-O2`, variables get `<optimized out>` and `next` jumps around. Debug with `-O0`.

## 2. The practice program

```c
#include <stdio.h>
#include <string.h>

#define DAYS 4

static double average(const double *t, int n)
{
	double sum = 0.0;
	for (int i = 0; i < n; i++)
		sum += t[i];
	return n / sum;               /* bug: operands swapped */
}

static int name_len(const char *name)
{
	return (int)strlen(name);     /* crashes if name is NULL */
}

int main(int argc, char *argv[])
{
	double temps[DAYS] = { 20.0, 22.0, 19.0, 23.0 };
	double avg = average(temps, DAYS);
	printf("avg = %.2f\n", avg);

	const char *city = argc > 1 ? argv[1] : NULL;
	printf("city has %d letters\n", name_len(city));
	return 0;
}
```

```
$ gcc -std=c11 -Wall -Wextra -g -O0 -o temps temps.c
$ ./temps Austin
avg = 0.05                ← should be 21.00
city has 6 letters
$ ./temps
avg = 0.05
Segmentation fault (core dumped)      exit code 139
```

It has two kinds of bug: **a wrong answer** (logic) and **a crash**. GDB finds them in different ways.

## 3. The core commands

| Command | Short | What it does |
|---|---|---|
| `run [args]` | `r` | start the program (args after `run`, like on the command line) |
| `run < input.txt` | | start it with stdin from a file. Great for the calculator: no retyping |
| `break average` / `break 10` | `b` | stop when entering a function, or at a line |
| `break 10 if i == 2` | | stop only when the condition holds |
| `next` | `n` | run the current line; **step over** function calls |
| `step` | `s` | run the current line; **step into** a function call |
| `finish` | | run until the current function returns, and show the return value |
| `continue` | `c` | run until the next breakpoint |
| `print expr` | `p` | show a value. Any C expression: `p t[0]`, `p n / sum`, `p *t@n` |
| `display expr` | | print `expr` automatically every time the program stops |
| `info locals` / `info args` | | all local variables / all parameters of the current function |
| `backtrace` | `bt` | the call stack: who called whom to get here |
| `frame N` / `up` / `down` | | move between stack frames to inspect callers' variables |
| `list` | `l` | show source around the current line |
| `watch var` | | stop whenever `var` changes, showing old and new values |
| `delete` | | remove all breakpoints and watchpoints |
| `quit` | `q` | leave |

Pressing **Enter** on an empty line repeats the last command, which is handy for `next next next`.

## 4. Finding a wrong answer: breakpoint and step

The program says the average is 0.05. Is the problem in the summing or in the division?

```
(gdb) break average
(gdb) run Austin
Breakpoint 1, average (t=0x7fffffffcb30, n=4) at temps.c:8
8		double sum = 0.0;
(gdb) info args
t = 0x7fffffffcb30
n = 4
(gdb) print *t@n                 ← "n elements starting at *t"
$2 = {20, 22, 19, 23}
(gdb) next
(gdb) next
...
(gdb) finish
0x0000555555555271 in main (argc=2, argv=...) at temps.c:22
22		double avg = average(temps, DAYS);
Value returned is $4 = 0.047619047619047616
```

The inputs are right (`{20, 22, 19, 23}`, `n = 4`) and the result is wrong, so the bug is inside `average`. Stopping at the `return` line (`break 11`) and testing both orders settles it:

```
(gdb) print n / sum
$1 = 0.047619047619047616
(gdb) print sum / n
$2 = 21
```

**The habit:** check the inputs to a function, then the output. If the inputs are good and the output is bad, the bug is between them.

### `print *t@n`: arrays through a pointer

Inside `average`, `t` is a pointer (the array decayed when it was passed), so `print t` only shows an address. `*t@n` means "show `n` items starting at `*t`". Back in `main`, `print temps` shows the whole array, because there it's a real array.

## 5. Watching a value change

To see each step of the sum:

```
(gdb) break 10 if i == 2
(gdb) run X
Breakpoint 1, average (t=..., n=4) at temps.c:10
10			sum += t[i];
(gdb) print i
$1 = 2
(gdb) print t[i]
$2 = 19
(gdb) watch sum
Hardware watchpoint 2: sum
(gdb) continue
Hardware watchpoint 2: sum

Old value = 61
New value = 84
```

When the function returns, GDB removes the watchpoint itself: "Watchpoint 2 deleted because the program has left the block in which its expression is valid."

`watch` is the tool for "who changed this?" questions, such as a counter that goes past the size of its array.

## 6. Finding a crash: run, then `bt`

Run without a breakpoint and let it crash:

```
(gdb) run
Program received signal SIGSEGV, Segmentation fault.
__strlen_evex () at ../sysdeps/x86_64/multiarch/strlen-evex-base.S:81
(gdb) bt
#0  __strlen_evex () at ../sysdeps/x86_64/multiarch/strlen-evex-base.S:81
#1  0x0000555555555208 in name_len (name=0x0) at temps.c:16
#2  0x00005555555552bf in main (argc=1, argv=0x7fffffffcca8) at temps.c:26
```

How to read a backtrace:

- **Frame `#0` is where it died**, often deep inside the C library (here glibc's `strlen`). The "No such file or directory" warning about `.S` files is normal: you don't have glibc's source. That's not your bug.
- **Go down the list to the first frame in *your* file.** That's `#1 name_len (name=0x0)` at `temps.c:16`. GDB even shows the argument: `name=0x0`, a NULL pointer.
- **Keep going to see where the bad value came from:**

```
(gdb) frame 2
#2  ... in main (argc=1, ...) at temps.c:26
(gdb) print city
$2 = 0x0
(gdb) info locals
temps = {20, 22, 19, 23}
avg = 0.047619047619047616
city = 0x0
```

`city` is NULL because `argc` is 1. The crash happens in `strlen`, but the cause is in `main`. That's typical: **where it crashes and where the bug is are often different places.** `bt` and `frame` let you walk back from one to the other.

Exit code 139 = 128 + 11, and 11 is the signal number of `SIGSEGV`.

## 7. Documenting a bug (the lab asks for this)

For each bug, write three things. Example for the division bug above:

| | |
|---|---|
| **Symptom** | `./temps` prints `avg = 0.05`; the expected value is 21.00 |
| **GDB commands** | `break average`, `run`, `print *t@n` (inputs correct), `finish` (returned 0.0476), `print sum / n` at line 11 (= 21) |
| **Fix** | line 11: `return sum / n;`. Re-ran: `avg = 21.00` |

Keep it in a `DEBUG_LOG.md` next to `calc.c`, or in the lab README, whichever you like.

---

## Lab checklist

From the [module brief](../../../../part-01-programming-foundations/module-01-05-debugging-git/README.md#lab-1-debug-the-buggy-calculator) and this lab's [README](README.md):

- [ ] `make` builds `calc` with no warnings
- [ ] Reproduce each wrong behavior **before** fixing it, and write down the exact input that triggers it
- [ ] Use a breakpoint, not `printf`, to locate each logic bug (the README hints that one is in `apply_op`)
- [ ] Do at least 6 calculations in a row and watch what happens. Use `watch` or `print` on the counter to see the moment it goes wrong
- [ ] Tip: put your test inputs in a file and use `run < inputs.txt` in GDB, so each try is one command
- [ ] For every bug: symptom, the GDB commands that revealed it, the fix (section 7)
- [ ] After fixing: rebuild, re-run the same inputs, and confirm the right output
- [ ] Bonus: build once with `-fsanitize=address` and see whether it points at a bug without GDB
- [ ] Only then compare against `BUGS.md`. Did you find anything it doesn't list?
- [ ] Module exit criterion: "Buggy calculator fixed using GDB in under 30 minutes". To check it, reset the file (`git stash` or `git checkout -- calc.c`) and redo the lab against a timer
