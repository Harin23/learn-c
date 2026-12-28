# Notes — Module 2.3: Stack, Heap and Static Memory

Background for the [lab sheet](README.md). Every example and output below was compiled and run with GCC 15.2 (`-std=c11 -Wall -Wextra -Wpedantic -g -O0`) and GDB 17.1 on x86-64 Linux on 2026-12-27, except where a note says it's reasoning only. Your exact addresses will differ. The *patterns* are what matter.

---

## 1. The address space, low to high

Ran one program with one object of each kind (`where.c`). Sorted output:

```
code   probe()            0x6381edf791a9    ← the function's machine code   (.text)
rodata banner             0x6381edf7a004    ← static const char banner[]    (.rodata)
data   initialized_global 0x6381edf7c010    ← int initialized_global = 5;   (.data)
bss    zero_global        0x6381edf7c018    ← int zero_global;              (.bss)
       static counter     0x6381edf7c01c    ← static int counter = 0;       (.bss too!)
heap   heap               0x638206235010    ← malloc(16)
stack  local              0x7ffe3bbaa9fc    ← int local;  (way up high)
```

As a picture:

```
high  ┌──────────────┐ 0x7ffe...
      │    stack     │  locals, one frame per active call; grows ↓
      │      ↓       │
      │              │
      │      ↑       │
      │    heap      │  malloc; grows ↑
      ├──────────────┤ 0x6382...
      │ .bss         │  globals/statics that start at zero
      │ .data        │  globals/statics with a nonzero initial value
      │ .rodata      │  string literals, const globals
      │ .text        │  code
low   └──────────────┘ 0x6381...
```

`nm ./where` shows which section each symbol went to (ran):

```
0000000000002004 r banner               r = read-only data
0000000000004010 D initialized_global   D = initialized data
0000000000004018 B zero_global          B = bss (zero-initialized)
000000000000401c b counter.0            b = bss, lowercase = not visible outside this file (static)
00000000000011a9 t probe                t = text (code), static
```

`static int counter = 0;` went to **.bss**, not .data. A value of zero doesn't need to be stored in the file, so the compiler treats it like "no initializer". Statics and globals **always** start at zero if you don't initialize them. Locals don't (2.5 notes).

| Kind | Where | Lives until |
|---|---|---|
| global, `static` local | .data / .bss | program end |
| automatic local (`int x;` in a function) | stack | the function returns |
| `malloc` block | heap | `free` |
| the pointer variable holding a `malloc` result | usually stack! | the function returns |

The last row is a classic confusion. `int *heap_var = malloc(...)` creates **two** things: a heap block, and a stack variable holding its address. `heap_var` gives the heap address; `&heap_var` gives a stack address.

**Printing a function's address:** `(void *)probe` triggered a warning under `-Wpedantic`: `ISO C forbids conversion of function pointer to object pointer type`. Function pointers and data pointers aren't required to be the same size. See the Project 10 notes for a warning-free way.

## 2. Why addresses change every run: ASLR

Two runs of the same program (ran): the code was at `0x6381edf791a9` and then at `0x64eb8c7f11a9`. Every region moved, but the **last three hex digits stayed the same** (`1a9`, `004`, `010`). The kernel's Address Space Layout Randomization shifts each region by a random multiple of the page size (4096 = `0x1000`), so the offset inside a page doesn't change. It's a security feature: an attacker can't hard-code addresses.

To switch it off for one run: `setarch -R ./where`. Ran it twice: identical both times (`0x5555555551a9` for the code). GDB does the same by default, which is why GDB addresses look like `0x5555...` and `0x7fffffff...`.

## 3. Dangling pointers: returning the address of a local

When a function returns, its frame is released, and the next call reuses that memory. A pointer into it now points at whatever comes next.

```c
static int *bad_pointer(void)  { int value = 99; return &value; }
static int *bad_pointer2(void) { int value = 99; int *p = &value; return p; }
```

Ran:

```
dang.c:2: warning: function returns address of local variable [-Wreturn-local-addr]
r = (nil)                               ← bad_pointer: GCC returned NULL instead!
*r2 = 99                                ← bad_pointer2: looks fine...
*r2 after another call = 1234           ← ...until another call reuses the stack
```

Two surprises:

1. **GCC replaced the direct `return &value` with `return NULL`.** It knows the address is useless, so dereferencing it crashes on NULL instead of reading stale data. That's undefined behavior handled in GCC's own way. Don't rely on it.
2. The indirect version got **no warning** and returned the real (dead) address. It printed `99` because nothing had overwritten that spot yet. One unrelated call later, it read `1234`, the other function's local.

This is the lab's "don't rely on it worked once". ASan finds it if you enable a check that's off by default:

```
$ ASAN_OPTIONS=detect_stack_use_after_return=1 ./dang_asan
ERROR: AddressSanitizer: stack-use-after-return on address ...
READ of size 4 ...
    #0 ... in main dang.c:9
```

**Fixes:** let the caller own the storage (`void get(int *out)`), or allocate on the heap (the caller frees), or make it `static` (one shared copy; fine for constants, surprising for anything else).

## 4. Stack frames and `info frame`

Recursion `depth(n)` printing `&frame` at each level (ran):

```
depth 0: &frame = 0x7ffeddb910f4
depth 1: &frame = 0x7ffeddb910c4      ← 0x30 = 48 bytes lower
depth 2: &frame = 0x7ffeddb91094
depth 3: &frame = 0x7ffeddb91064
```

Each call is 48 bytes **lower**: on x86-64 Linux the stack grows toward lower addresses. 48 bytes = this function's frame: its locals, saved registers and return address, padded to a 16-byte multiple.

In GDB, stopped in the 3rd call (`break depth if n == 2`):

```
(gdb) bt
#0  depth (n=2, max=3) at depth.c:2
#1  0x00005555555551c7 in depth (n=1, max=3) at depth.c:5
#2  0x00005555555551c7 in depth (n=0, max=3) at depth.c:5
#3  0x00005555555551f5 in main () at depth.c:7
(gdb) info frame
Stack level 0, frame at 0x7fffffffcb00:
 rip = 0x55555555517b in depth (depth.c:2); saved rip = 0x5555555551c7
 called by frame at 0x7fffffffcb30
 Arglist at 0x7fffffffcaf0, args: n=2, max=3
 Locals at 0x7fffffffcaf0, Previous frame's sp is 0x7fffffffcb00
 Saved registers:
  rbp at 0x7fffffffcaf0, rip at 0x7fffffffcaf8
```

Reading it:

| Line | Means |
|---|---|
| `frame at 0x...cb00` | this frame's base (the "canonical frame address") |
| `called by frame at 0x...cb30` | the caller's frame is 0x30 = 48 bytes **higher** |
| `saved rip = 0x...51c7` | the **return address**: where execution continues in the caller. It matches the `0x...51c7` in `bt` line `#1` |
| `rip at 0x...caf8` | where that return address is stored on the stack |
| `rbp at 0x...caf0` | where the caller's frame pointer was saved |
| `Arglist at` / `Locals at` | where GDB measures from. On x86-64 the first six integer arguments arrive in **registers**, and at `-O0` the function copies them into its frame (reasoning, from the System V ABI) |

Sketch for the lab, from that output:

```
0x...cb30  ┌────────────── depth(n=1) frame ──────────────┐
           │ ...                                          │
0x...cb00  ├────────────── depth(n=2) frame ──────────────┤
0x...caf8  │ return address → 0x...51c7 (back into n=1)   │
0x...caf0  │ saved rbp of n=1                             │
           │ locals: frame, copies of n and max           │
           └──────────────────────────────────────────────┘  ← lower addresses
```

**A gotcha:** at that breakpoint `info locals` printed `frame = 0`. Breaking on a function **name** stops *before* its first line has run, so locals still hold leftover values. `next` once before trusting them.

## 5. Stack overflow

The stack has a fixed limit. `ulimit -s` printed `8192` (KiB = 8 MiB) here. Unbounded recursion with a 256-byte local:

```
warning: infinite recursion detected [-Winfinite-recursion]
Segmentation fault (core dumped)       exit 139
```

The same happens with one huge local, such as `int big[10000000];` (40 MB > 8 MiB). That's reasoning, not run. Large or run-time-sized data belongs on the heap.

## 6. Padding and alignment (preview of Part 6)

Each type wants to start at an address that's a multiple of its size (an `int` at a multiple of 4). The compiler adds invisible padding to make that true. Ran:

```c
struct A { char c; int i; char d; };   // size 12, offsets c=0 i=4 d=8
struct B { int i; char c; char d; };   // size 8,  offsets i=0 c=4 d=5
```

Same three fields, 4 bytes apart in size. `A` has 3 padding bytes after `c` (so `i` lands on 4) and 3 more at the end (so the next `struct A` in an array also starts aligned). Ordering fields from largest to smallest usually minimizes padding. Use `offsetof` (`<stddef.h>`) to see it, and never assume `sizeof(struct)` is the sum of its fields.

---

## Check yourself

- `int *p = malloc(sizeof *p);` inside a function. Where do `p` and `*p` live, and which one disappears when the function returns?
- Why did the dangling pointer print 99 the first time?
- From the `bt` above: which address is the return address of frame `#0`, and where is it stored?
- Why are `static` and global variables zero by default, but locals aren't?
