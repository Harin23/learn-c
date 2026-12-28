# Notes — Module 2.2: Dynamic Memory

Background for the [lab sheet](README.md). The examples use `double` buffers and labels, so `str_dup`, the grow array and Project 9 are still yours.

Every example and output below was compiled and run with GCC 15.2 (`-std=c11 -Wall -Wextra -Wpedantic -g -O0`, with `-fsanitize=address,undefined` where noted) on 2026-12-27. Man page quotes are from `man 3 malloc` on this machine. **Valgrind isn't installed here** (`sudo apt install valgrind` needs you), so leak reports below come from AddressSanitizer's leak checker. Valgrind is covered in 2.5.

---

## 1. Why the heap

Locals live only until their function returns (2.3 goes deeper). A local array's size is fixed when you write the code. The heap gives you memory that

- has a size chosen **at run time** (`n` from the user), and
- lives **until you `free` it**, across function returns.

The price: *you* are responsible for freeing it exactly once, and never touching it afterwards.

## 2. `malloc`, and the `sizeof *p` habit

```c
double *buf = malloc(n * sizeof *buf);
if (buf == NULL) {
	perror("malloc");
	return 1;
}
```

- `malloc` takes a size **in bytes** and returns `void *`. C converts that to any object pointer type without a cast. (C++ needs the cast; C doesn't.)
- `sizeof *buf` instead of `sizeof(double)`: if you later change `buf`'s type, the size follows automatically.
- "On error, these functions return NULL and set errno" (man 3 malloc). Check every call.
- `n * sizeof *buf` can **overflow** for a huge `n` and quietly allocate a small block. The man page says so directly: "an integer overflow would not be detected in the following call to malloc(), with the result that an incorrectly sized block of memory would be allocated". `calloc(n, size)` checks this for you.

## 3. `malloc` vs `calloc`: garbage vs zeros

`malloc` memory is **uninitialized**. `calloc` "The memory is set to zero" (man 3 malloc). Ran: `calloc(4, sizeof(int))` printed `0 0 0 0`.

Reading `malloc`'d memory before writing it is a bug, even if it happens to be 0. In 2.5 an ASan build showed a fresh `malloc` block holding `-1094795586` = `0xbebebebe`. ASan fills new blocks with that pattern on purpose, so code that relies on zeros breaks visibly.

## 4. `realloc`: the pattern, and why

```c
size_t new_cap = cap * 2;
double *tmp = realloc(buf, new_cap * sizeof *tmp);
if (tmp == NULL) {
	free(buf);          // or keep using buf at the old size; it's still valid
	return -1;
}
buf = tmp;
cap = new_cap;          // only after success
```

From man 3 realloc:

- "If these functions fail, the original block is left untouched; it is not freed or moved."
- "If the area pointed to was moved, a free(p) is done."

Put those together and **`buf = realloc(buf, ...)` is a bug**: on failure it overwrites your only pointer to the old block with `NULL`. That's a leak, and you've lost the data. That's the "why must the return value be assigned carefully" exit criterion.

**It may move, so never keep old pointers into the block.** Ran a doubling loop of 1000 `double`s from capacity 4:

```
plain build:      size=1000 cap=1024 reallocs=8     (block never moved on this run)
ASan build:       moved at cap 4 -> 8, 8 -> 16, ... 512 -> 1024   (moved every time)
```

On a normal build the block happened to grow in place every time. Under ASan it moved **every** time: ASan's allocator does that, so stale pointers get caught. Code that "works" without ASan can still be wrong.

**Why doubling:** 8 reallocs for 1000 items (4→8→…→1024). Adding a fixed amount (say +4 each time) would need about 250. Doubling keeps the copying cost per append constant on average.

Two more facts from the man page: `realloc(NULL, size)` "is equivalent to malloc(size)" (ran: non-NULL), so a buffer can start as `NULL` with capacity 0. And `free(NULL)`: "If p is NULL, no operation is performed" (ran: fine).

## 5. Ownership: who frees what

Every allocation needs exactly one owner responsible for freeing it. Write it down where the function is declared:

```c
/* Returns a newly allocated copy of `name` with a prefix.
 * Caller owns the result and must free() it. Returns NULL on allocation failure. */
char *make_label(const char *name);
```

Three common patterns: **the caller frees** (strdup-style), **the struct owns it and its `*_free` function frees it** (Project 9's `ia_free`), and **ownership transfers** (`name_list_add` in the 2.5 leaky lab "takes ownership").

A leak caught by ASan. Ran: `a = make_label("left"); a = make_label("right"); free(a);`. The first block's pointer was overwritten:

```
==54==ERROR: LeakSanitizer: detected memory leaks

Direct leak of 5 byte(s) in 1 object(s) allocated from:
    #0 ... in malloc
    #1 ... in make_label .../leak.c:3
    #2 ... in main .../leak.c:4
```

The trace shows **where the leaked block was allocated**, not where you forgot to free it. You work backwards: who held that pointer, and where did it get lost? 5 bytes = `"left"` + `'\0'`.

## 6. Strings on the heap: the `+ 1`

`strlen("left")` is 4, but the string takes 5 bytes. Allocate `strlen(s) + 1`. If you forget it, the `'\0'` (or `strcpy`'s last byte) is written one past the block. That's a `heap-buffer-overflow` in ASan, an off-by-one from Lab 1.5.2 on the heap.

## 7. The bugs, as ASan sees them

| Bug | Plain build (ran) | ASan says (ran) |
|---|---|---|
| use after free: `free(p); printf("%d", *p);` | GCC warned `pointer 'p' used after 'free' [-Wuse-after-free]`; printed `-2069094326` | `heap-use-after-free ... READ of size 4`, plus "freed by thread T0 here" and "previously allocated by thread T0 here", each with a line number |
| double free: `free(p); free(p);` | same warning; glibc: `free(): double free detected in tcache 2`, **Aborted**, exit 134 | `attempting double-free` |
| leak | nothing at all | `LeakSanitizer: detected memory leaks` (§5) |

The compiler only warned because each example was small and obvious. In real code, with the pointer passing through functions and structs, there's usually no warning. Once a pointer has been freed, set it to `NULL` if it's going to stay around (`free(a->data); a->data = NULL;`). Then a second `free` does nothing, and a use crashes loudly on NULL.

## 8. Simulating failure with `SIZE_MAX / 2`

Ran with the size computed at run time:

```
plain:  malloc(9223372036854775807) failed: Cannot allocate memory      exit=1
ASan:   ERROR: AddressSanitizer: requested allocation size 0x7fffffffffffffff ... exceeds maximum supported size
        exit=1   (ASan killed it; your error message never ran)
ASan +  ASAN_OPTIONS=allocator_may_return_null=1:
        malloc(9223372036854775807) failed: Cannot allocate memory      exit=1
```

So under ASan, set `ASAN_OPTIONS=allocator_may_return_null=1` to test your own failure path.

With a **constant** `malloc(SIZE_MAX)`, GCC warns at compile time: `argument 1 value '18446744073709551615' exceeds maximum object size 9223372036854775807 [-Walloc-size-larger-than=]`. The man page explains the limit: "Attempting to allocate more than PTRDIFF_MAX bytes is considered an error".

## 9. `size_t`: unsigned, so it can't go below zero

Ran:

```
n - 1 = 18446744073709551615          ← size_t n = 0; n - 1 wraps around
for (size_t i = 2; i >= 0; i--)  →  2 1 0 18446744073709551615 ...   (never stops)
```

`-Wextra` warned: `comparison of unsigned expression in '>= 0' is always true [-Wtype-limits]`. For a countdown with `size_t`, use `for (size_t i = n; i-- > 0; )`, or loop upward. Print `size_t` with `%zu`.

---

## Check yourself

- What exactly goes wrong with `p = realloc(p, bigger)` when `realloc` fails?
- Why can't you keep a `double *` into a buffer across an append that might grow it?
- A leak report points to a `malloc` line. Why isn't that the line to fix?
- When is `calloc(n, size)` safer than `malloc(n * size)`, apart from the zeroing?
