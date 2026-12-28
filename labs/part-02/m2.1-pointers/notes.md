# Notes — Module 2.1: Pointers

Background for the [lab sheet](README.md). The examples use `double`s, `char` counting and other made-up functions, so `swap`, the reverse and `array_sum` are still yours.

Every example and output below was compiled and run with GCC 15.2 (`-std=c11 -Wall -Wextra -Wpedantic -g -O0`, and with `-fsanitize=address,undefined` where noted) and GDB 17.1 on 2026-12-27, except where a note says it's reasoning only. Addresses change every run (see 2.3 notes on ASLR).

---

## 1. A pointer is a variable that holds an address

```c
double temp = 21.5;
double *p = &temp;
```

Ran:

```
temp=21.5  &temp=0x7ffc2d3ed450  p=0x7ffc2d3ed450  *p=21.5  &p=0x7ffc2d3ed458
after *p = 30: temp=30
```

The box diagram the exit criteria ask for:

```
   address 0x...450               address 0x...458
  ┌──────────────┐               ┌──────────────────┐
  │   21.5       │ ◄──────────── │  0x...450        │
  └──────────────┘               └──────────────────┘
      temp                              p
  &temp  = 0x...450              &p = 0x...458   (p has its own address!)
  *p     = 21.5   (follow the arrow)
```

| Expression | Means | Type |
|---|---|---|
| `temp` | the value | `double` |
| `&temp` | where `temp` lives | `double *` |
| `p` | the address stored in `p` | `double *` |
| `*p` | the value at that address (follow the arrow) | `double` |
| `&p` | where `p` itself lives | `double **` |

The `*` means two things depending on where it appears. In a **declaration** (`double *p`), it means "p is a pointer". In an **expression** (`*p = 30`), it means "go to the address in p". Writing `*p = 30.0` changed `temp`, because that's where `p` points.

**`%p` needs `void *`:** `printf("%p", (void *)&x)`. The cast is required by the standard for `%p`, and it's what the lab asks for.

## 2. Why pointers: functions get copies

C passes **every** argument by value, so a function receives copies. To let a function change a caller's variable, pass the variable's address. The function then writes through it. Ran in GDB on a made-up `double_it(int *v)` called as `double_it(&n)`:

```
Breakpoint 1, double_it (v=0x7fffffffcb64) at dbl.c:2
(gdb) print v
$1 = (int *) 0x7fffffffcb64      ← the address...
(gdb) print *v
$2 = 21
(gdb) up
(gdb) print &n
$3 = (int *) 0x7fffffffcb64      ← ...is main's n
```

The pointer itself is still a copy. Changing `v` (`v = NULL`) inside the function doesn't affect the caller. Only `*v = ...` reaches back. A version taking `int v` changed nothing: `after copy: 21`, then `after ptr: 42`.

## 3. Pointer arithmetic moves by the *element* size

`p + 1` means "the next element", not "the next byte". Ran:

```
char*:   0x...494 -> 0x...495 (+1 bytes)
int*:    0x...460 -> 0x...464 (+4 bytes)
double*: 0x...470 -> 0x...478 (+8 bytes)
d+3 - d = 3 elements          ← subtracting pointers gives elements, type ptrdiff_t (%td)
```

And `a[i]` is defined as `*(a + i)`. Ran: `&d[2]` and `d + 2` print the same address. (`2[d]` even compiles and means the same thing. Don't write it, but it shows that `[]` is just arithmetic.)

Pointer arithmetic is only valid inside one array, plus "one past the end". `arr + n` is fine to compute and compare against, but not to dereference. Anything before `arr` or beyond `arr + n` is undefined behavior, even if you never dereference it (C11 6.5.6p8; from the standard, not something a test can show).

## 4. Arrays decay to pointers

In most expressions an array name turns into a pointer to its first element. Passing it to a function always does this, so **the function can't know the length**:

```c
static size_t count_in_fn(const double t[]) { return sizeof t / sizeof t[0]; }
```

GCC warns: `'sizeof' on array function parameter 't' will return size of 'const double *' [-Wsizeof-array-argument]`. Ran:

```
sizeof d in main = 32, count = 4; in function count = 1
```

`8 / 8 = 1`: inside the function `t` is just a pointer, so `sizeof t` is 8. That's why every array function takes a size parameter (`size_t n`).

## 5. `char *s = "..."` vs `char buf[] = "..."`

```c
char buf[] = "hello";   // an array of 6 chars, a copy you own: writable
char *s    = "hello";   // a pointer to a string literal: read-only
buf[0] = 'J';           // fine: "Jello"
s[0]   = 'J';           // undefined behavior
```

Ran (`stdbuf -o0` so the output appears before the crash):

```
buf=Jello sizeof buf=6 sizeof s=8
Segmentation fault (core dumped)          exit 139
```

Without `stdbuf -o0` the first line **didn't appear at all**. stdout to a pipe is buffered, and the crash threw the buffer away. Keep that in mind when "the last printf didn't print" makes you look in the wrong place. Print debug output to `stderr`, or run in GDB.

Make the compiler catch it: `-Wwrite-strings` makes literals `const char[]`, and then `char *s = "hello"` gives `initialization discards 'const' qualifier`. Habit: `const char *s = "hello";`.

## 6. Walking with pointers

The pattern: compute the end once, move a pointer until it reaches the end. A different function from the labs:

```c
static size_t count_above(const double *arr, size_t n, double limit)
{
	size_t count = 0;
	for (const double *p = arr; p < arr + n; p++)
		if (*p > limit)
			count++;
	return count;
}
```

Ran with ASan+UBSan: `{1.5, 9.25, -3.0, 4.0}` above 2.0 → `2`. With `n = 0` → `0`: the loop condition `arr < arr + 0` is false at once, so nothing is read.

Strings don't need `n`, because they end at `'\0'`:

```c
for (; *s != '\0'; s++)          // count_char("banana", 'a') → 3, ("", 'a') → 0 (ran)
	if (*s == ch) n++;
```

**The empty-string trap for reverse:** the usual two-pointer reverse sets `end = s + strlen(s) - 1`. For `""` that's `s - 1`, a pointer *before* the array. That's undefined behavior even if the loop then never runs (§3). Return early when the string is empty, or set `end` to `s + len` and decrement it before use. Ran a two-pointer loop on `""` with `end = s + strlen(s) - 1` under `-fsanitize=address,undefined`: it printed `swaps=0` with **no warning or report**. The loop happens to do nothing, and the sanitizers don't flag the bad pointer. So no tool will catch this one for you. The rule comes from the standard.

## 7. NULL and uninitialized pointers

```c
int *p;        // uninitialized: holds whatever bits were on the stack
*p = 3;        // writes to a random address
int *q = NULL; // "points nowhere", on purpose
printf("%d", *q);  // dereferencing NULL
```

GCC warned on the first: `'p' is used uninitialized [-Wuninitialized]`. Ran: **segfault, exit 139**. Rules:

- Initialize every pointer when you declare it: to a real address, or to `NULL`.
- Check before dereferencing anything that *can* be NULL: function parameters you document as allowed to be NULL, and later `malloc` results.
- A crash on NULL is the *good* case: it's loud. An uninitialized pointer might point at real memory and silently corrupt it.

## 8. `const` and pointers

Read the declaration **right to left**:

| Declaration | Read as | Can change `*p`? | Can change `p`? |
|---|---|---|---|
| `const int *p` | p is a pointer to an int that is const | no | yes |
| `int *const p` | p is a const pointer to an int | yes | no |
| `const int *const p` | both | no | no |

Ran the forbidden lines:

```
error: assignment of read-only location '*p1'     ← const int *p1;  *p1 = 5;
error: assignment of read-only variable 'p2'      ← int *const p2;  p2 = &b;
```

For function parameters, `const int *arr` is a promise to the caller: *I'll read your array, not change it*. Use it on every read-only pointer parameter (`array_sum`, `str_length`).

---

## Check yourself

- What does `print a` show in GDB inside `swap_int`, and why isn't it 10?
- `int *p = arr; p += 2;`. How many bytes did `p` move?
- Why can't a function find the length of an array passed to it?
- Why does `s[0] = 'J'` crash for `char *s = "hello"` but not for `char s[] = "hello"`?
