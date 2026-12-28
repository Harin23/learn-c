# Notes — Module 2.5: Finding Memory Bugs

Background for the [lab sheet](README.md). The examples are separate small programs, not `leaky.c`, so its bugs are still yours to find.

Everything marked *ran* was compiled with GCC 15.2 (`-std=c11 -Wall -Wextra -Wpedantic -g -O0`) and run on 2026-12-27, with GDB 17.1 and AddressSanitizer/UBSan.

**Valgrind is not installed on this machine, so no Valgrind output below was run by me.** Its message formats are described from the Valgrind manual, and each one is marked *(Valgrind, not run)*. Check them against your own first run, and trust your run where they differ.

---

## 1. Undefined behavior: why memory bugs are sneaky

The C standard calls out-of-bounds access, use-after-free, signed overflow, reading uninitialized locals and so on **undefined behavior** (UB). That doesn't mean "it crashes". It means *anything*: crash, wrong answer, correct answer today and wrong tomorrow. The optimizer is also allowed to assume UB never happens.

What that looked like in Part 2 runs:

- An off-by-one read summed to the **right** answer (1.5 notes).
- A dangling pointer printed the **right** value until another call reused the stack (2.3 notes).
- An overflowing copy changed a neighbouring field **without** a crash (§4 below).

So "my tests pass" isn't enough. You need tools that check every access.

## 2. Valgrind Memcheck

```bash
gcc -std=c11 -Wall -Wextra -g -O0 -o prog prog.c        # -g for line numbers; NO -fsanitize
valgrind --leak-check=full --show-leak-kinds=all ./prog < input.txt
valgrind --leak-check=full --track-origins=yes ./prog   # + where uninitialized values came from
```

Valgrind runs your *unchanged* binary on a simulated CPU and checks every memory access. It's slow (the Valgrind manual puts Memcheck at roughly 10–50× slower; not measured here), but you don't need to rebuild.

### Reading the reports *(Valgrind, not run)*

Each error is a kind plus one or more stack traces. Read the **top line of each trace that's in your own file**, like a GDB `bt`.

| Message | Means |
|---|---|
| `Invalid read of size 4` / `Invalid write of size 1` | accessed memory you don't own. The next lines say where the access happened |
| `Address 0x... is 0 bytes after a block of size 8 alloc'd` | …just past the end of a block (off-by-one). Then **where that block was allocated** |
| `Address 0x... is 0 bytes inside a block of size 8 free'd` | …inside a block that was already freed (use-after-free). Then where it was **freed**, then where it was **allocated** |
| `Invalid free() / delete / delete[] / realloc()` | freeing something that isn't a live heap block. Often a double free; the trace shows the first free too |
| `Conditional jump or move depends on uninitialised value(s)` | an `if`/loop depended on garbage. Add `--track-origins=yes` to see where the garbage came from |

The leak part, at exit:

```
HEAP SUMMARY:
    in use at exit: 64 bytes in 1 blocks
  total heap usage: ...
64 bytes in 1 blocks are definitely lost in loss record 1 of 1
   at 0x...: malloc (...)
   by 0x...: some_function (prog.c:LINE)     ← where it was ALLOCATED
LEAK SUMMARY:
   definitely lost: 64 bytes in 1 blocks
```

- **definitely lost**: no pointer to the block exists anymore. A real leak, always fix it.
- **indirectly lost**: only reachable through a definitely-lost block (for example the nodes of a list whose head leaked). Fixing the definite one usually fixes these.
- **possibly lost**: only a pointer into the *middle* of the block exists. Usually a bug.
- **still reachable**: still pointed to at exit, never freed. Not a "loss", but the module wants zero, so free it.

**The leak trace shows where memory was allocated, not where you forgot to free it.** You reason forward from that line: who received this pointer, who owns it, and which path dropped it? The same holds for ASan's leak report (2.2 notes §5).

A clean run ends with lines the project spec quotes:

```
ERROR SUMMARY: 0 errors from 0 contexts
All heap blocks were freed -- no leaks are possible
```

## 3. AddressSanitizer: the same bugs, from the compiler

```bash
gcc -std=c11 -Wall -Wextra -g -O0 -fsanitize=address,undefined -o prog prog.c && ./prog
```

ASan adds checks into the program when compiling, so it's much faster than Valgrind (ASan's own docs say about 2× slower than normal; not measured here). It stops at the **first** error. Reports seen in Part 2 (all ran):

| ASan message | Bug | Notes |
|---|---|---|
| `heap-buffer-overflow` | past the end of a `malloc` block | §4, 2.2 notes |
| `stack-buffer-overflow` | past the end of a local array | 1.5 off-by-one notes |
| `heap-use-after-free` | used after `free` | shows freed-by and allocated-by traces (2.2 notes §7) |
| `attempting double-free` | `free` twice | 2.2 notes §7 |
| `stack-use-after-return` | dangling pointer to a local | only with `ASAN_OPTIONS=detect_stack_use_after_return=1` (2.3 notes) |
| `LeakSanitizer: detected memory leaks` | leak | printed at exit |

**Don't combine them:** build with ASan *or* run under Valgrind, not both. ASan replaces `malloc` with its own allocator, and Valgrind expects to watch the normal one. (That's from both tools' documentation, not tried here.)

**What ASan doesn't catch: uninitialized reads.** Ran a program that sums into an uninitialized `int sum` and reads a fresh `malloc` block:

```
plain build:  total=1680360910  h[2]=0
ASan build:   total=240418054   h[2]=-1094795586      ← no ASan error, exit 0
```

Garbage both times, and ASan stayed silent. (`-1094795586` is `0xbebebebe`, the pattern ASan fills new blocks with.) Valgrind's `Conditional jump ... uninitialised value(s)` is the tool for this one. The compiler helps a bit: at `-O0` it warned only about the heap read (`'*<unknown>' may be used uninitialized`). Only at **`-O2`** did it also warn `'sum' may be used uninitialized`.

### UBSan for arithmetic

`-fsanitize=undefined` catches UB that isn't about memory. Ran a signed overflow:

```
ub.c:3:78: runtime error: signed integer overflow: 2147483647 + 1 cannot be represented in type 'int'
-2147483648
```

## 4. Hardware watchpoints: "who wrote this?"

The case where you need GDB: a value changes and you don't know why. A different struct from the lab's:

```c
typedef struct { char tag[8]; int score; } Rec;

Rec *r = malloc(sizeof *r);
r->score = 50;
const char *src = "overlong-tag";              // 12 chars + '\0' = 13 bytes
for (size_t i = 0; i <= strlen(src); i++)      // copies 13 bytes into tag[8]
	r->tag[i] = src[i];
printf("score = %d\n", r->score);
```

Plain run printed `score = 1734439981`, with no crash. GDB (ran):

```
(gdb) break 8
(gdb) run
(gdb) next                          ← run line 8, so score is 50
(gdb) watch -l r->score
Hardware watchpoint 2: -location r->score
(gdb) continue

Hardware watchpoint 2: -location r->score
Old value = 50
New value = 45                      ← 45 is '-', the 9th character of "overlong-tag"
main () at heapov.c:10
(gdb) print i
$2 = 8                              ← writing tag[8], one past the end of tag
(gdb) print r->tag
$3 = "overlong"
```

- **`watch -l expr`** (`-location`) watches the *memory address* of `r->score`, not the expression. Without `-l`, GDB would re-evaluate `r->score`, and stop watching when `r` goes out of scope.
- GDB stops on the line **after** the write. The write happened on the previous iteration, at `i == 8`.
- "Hardware": the CPU itself traps the write (x86 has a few debug registers), so it's fast. A software watchpoint single-steps and is very slow.

**The ASan comparison, which is why the lab uses a watchpoint:** the same program under ASan reported

```
ERROR: AddressSanitizer: heap-buffer-overflow ... WRITE of size 1
    #0 ... in main heapov.c:11
0x... is located 0 bytes after 12-byte region
```

That's the write at **byte 12**, past the end of the whole 12-byte struct. The writes at bytes 8–11 that overwrote `score` were *inside* the `malloc` block, and ASan only knows block boundaries, not field boundaries. It didn't flag them. With a bare `char *tag = malloc(8)` and the same loop, ASan flagged the very first bad byte (`0 bytes after 8-byte region`). Fields inside one allocation are where watchpoints beat sanitizers.

## 5. Habits for the rest of the curriculum

- Build with `-Wall -Wextra -g`. Once in a while also build with `-O2` just for its extra warnings.
- Run tests with `-fsanitize=address,undefined`. Before calling something done, also run it under Valgrind (a separate build without sanitizers).
- Initialize at declaration: `int sum = 0;`, `char *p = NULL;`.
- After `free(p)`, set `p = NULL` if `p` lives on.
- Write the owner of every allocation in a comment. One owner, one `free`.
- Pass sizes with arrays. Check every index against them.
- Check every `malloc`, `realloc`, `fopen`, `strtol` result.

## 6. Part 2 oral checklist: where each answer is

| Question | Notes |
|---|---|
| 1. Stack vs heap allocation | 2.3 §1, 2.2 §1 |
| 2. Use after `free` | 2.2 §7, §3 here |
| 3. Pointer so a function can modify caller data | 2.1 §2 |
| 4. What Valgrind reports for a leak | §2 here |
| 5. Why returning a pointer to a local is wrong | 2.3 §3 |
| 6. What a function pointer is used for | 2.4 §3 |
