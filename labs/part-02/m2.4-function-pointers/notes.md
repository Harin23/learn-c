# Notes — Module 2.4: Function Pointers and Error Handling

Background for the [lab sheet](README.md). The examples use shapes, character transforms and `double`s, so the calculator, `map_int` and `parse_positive_int` are still yours.

Every example and output below was compiled and run with GCC 15.2 (`-std=c11 -Wall -Wextra -Wpedantic -g -O0`, `-fsanitize=address,undefined` where noted) on 2026-12-27, except where a note says it's reasoning only.

---

## 1. A function has an address too

A function's code lives in memory (`.text`, 2.3 notes), so you can store its address in a variable and call it later.

```c
double (*f)(double) = area_square;   // f: pointer to a function taking double, returning double
f(3);       // 9
(*f)(3);    // 9 too: both call syntaxes work (ran)
```

`sizeof f` was 8 here.

**Reading the syntax:** start at the name and work outward. `double (*f)(double)`: `f` is… `*` a pointer… `(double)` to a function taking a double… `double` returning a double. The parentheses around `*f` matter: `double *f(double)` declares a *function* that returns `double *`.

## 2. `typedef` makes it readable

```c
typedef void (*CharFn)(char *);      // CharFn = "pointer to function(char *) returning void"
static void each_char(char *s, CharFn fn);
```

Without it, every parameter and array of these spells out the whole signature. The module's `typedef int (*BinOp)(int, int);` is the same shape.

The types must match exactly. Ran: assigning `int neg(int)` to a `BinOp`:

```
error: initialization of 'BinOp' {aka 'int (*)(int,  int)'} from incompatible pointer type 'int (*)(int)' [-Wincompatible-pointer-types]
```

That's an **error** in GCC 15, not just a warning. Calling a function through the wrong type is undefined behavior, so the compiler refuses.

## 3. Callbacks and dispatch tables

**Callback:** generic code that receives behavior as a parameter.

```c
static void upper(char *c) { *c = (char)toupper((unsigned char)*c); }
static void hide(char *c)  { if (*c != ' ') *c = '*'; }
static void each_char(char *s, CharFn fn) { for (; *s; s++) fn(s); }

each_char(a, upper);   // "HELLO YOU"
each_char(b, hide);    // "***** ***"     (ran)
```

`each_char` doesn't know or care what happens to each character.

**Dispatch table:** an array of function pointers indexed by an enum. It replaces a `switch` that only calls functions.

```c
typedef enum { SHAPE_SQUARE, SHAPE_CIRCLE, SHAPE_COUNT } Shape;

static double (*const AREA[SHAPE_COUNT])(double) = {
	[SHAPE_SQUARE] = area_square,
	[SHAPE_CIRCLE] = area_circle,
};

for (Shape s = 0; s < SHAPE_COUNT; s++)
	printf("shape %d area(2) = %g\n", (int)s, AREA[s](2.0));
```

Ran: `4` and `12.5664`.

- `SHAPE_COUNT` as the last enum value gives the array size for free. Add a shape and the count follows.
- **Designated initializers** (`[SHAPE_SQUARE] = ...`) tie each entry to its enum name, so reordering the enum can't silently mismatch them. Any entry you leave out is `NULL`, so check before calling if that can happen.
- `const` after the `*` makes the table itself read-only: nobody can swap a function at run time.

You'll see this everywhere in the Linux kernel: `struct file_operations` is a struct of function pointers (Part 9).

## 4. Callbacks that need extra data: `void *context`

`map_int(arr, n, fn)` with `int fn(int)` can't express "add *k*" for a *k* chosen at run time. The function only gets the element. The standard fix is to pass an extra `void *` through to the callback:

```c
typedef int (*IntFnCtx)(int value, void *ctx);
void map_int_ctx(int *arr, size_t n, IntFnCtx fn, void *ctx);

static int add_k(int v, void *ctx) { return v + *(const int *)ctx; }
int k = 5;
map_int_ctx(a, n, add_k, &k);
```

Ran (with a function named `map_ctx`, not your `map_int`): `{1, 2, 3}` with `k = 5` → `6 7 8`. It's the same idea as `qsort_r`, which `man 3 qsort` describes: the extra `arg` means "the comparison function does not need to use global variables to pass through arbitrary arguments". Not required by the lab. It's here to answer the lab sheet's practice question.

## 5. `qsort` and the comparator trap

```c
void qsort(void *base, size_t nmemb, size_t size, int (*compar)(const void *, const void *));
```

`qsort` was written once for **every** type, so it only sees bytes: a start address, a count and an element size. It hands your comparator two `const void *` pointing at elements, and only you know they're `int`s (or `double`s, or structs). Cast them back:

```c
static int cmp_desc_double(const void *a, const void *b)
{
	double x = *(const double *)a, y = *(const double *)b;
	return (x < y) - (x > y);          // descending
}
```

Ran on `{1.5, -2.0, 9.75}`: `9.75 1.5 -2`.

**Don't return `a - b`.** Ran both on `{3, INT_MIN, 7, INT_MAX, -2}`:

```
3 7 2147483647 -2147483648 -2      ← return x - y;      (wrong order!)
-2147483648 -2 3 7 2147483647      ← return (x > y) - (x < y);
```

UBSan explains it: `runtime error: signed integer overflow: 3 - -2147483648 cannot be represented in type 'int'`. The subtraction overflows and the sign flips. `(x > y) - (x < y)` is always −1, 0 or 1. That form also works for `double`s, where `x - y` would be truncated to `int`.

## 6. Error handling: codes, out-parameters, `errno`

The shape the module wants:

```c
ParseResult parse_positive_int(const char *s, int *out);
//  ^ status in the return value        ^ the actual result through a pointer
```

The return value says *whether* it worked. The out-parameter carries the result **only** when it did. This avoids "magic" error values like returning `-1` or `0`, which might also be valid answers. (Lab 1's `safe_div` returning 0 has exactly that problem.)

`strtol` gives you everything needed to tell the failures apart. Ran:

| Input | value | chars consumed (`end - s`) | `errno` | rest |
|---|---|---|---|---|
| `"42"` | 42 | 2 | 0 | `""` |
| `""` | 0 | 0 | 0 | `""` |
| `"abc"` | 0 | 0 | 0 | `"abc"` |
| `"12abc"` | 12 | 2 | 0 | `"abc"` |
| `"99999999999999999999"` | 9223372036854775807 (`LONG_MAX`) | 20 | `ERANGE` | `""` |
| `"-5"` | -5 | 2 | 0 | `""` |
| `" 7"` | 7 | 2 | 0 | `""` (leading space skipped) |

So: nothing consumed means empty or invalid. Leftover characters mean invalid (your choice). `errno == ERANGE` means overflow. A value that fits in `long` but is above `INT_MAX` is also overflow for an `int` result. Set `errno = 0` **before** the call: `strtol` sets it on error but never clears it.

## 7. `assert` vs error codes

```c
#include <assert.h>
assert(a != NULL && i >= 0 && i < n);
```

Ran with a bad index:

```
as: as.c:3: get: Assertion `a != NULL && i >= 0 && i < n' failed.
Aborted (core dumped)        exit 134
```

Built with `-DNDEBUG`: the assert **vanished**, and the same call printed `32764` (an out-of-bounds read) and exited 0. GCC even warned `unused parameter 'n'`, because `n` was only used inside the assert.

| Use | For | Example |
|---|---|---|
| `assert` | **your** bugs: things that can't happen if the code is right | NULL passed to an internal function that documents "never NULL" |
| error code | things that **can** happen at run time | bad user input, a missing file, `malloc` failing |

Never put required work inside an `assert` (`assert(fclose(f) == 0)` disappears with `NDEBUG`). Never use `assert` to validate user input.

**Fail fast vs recover:** a library function (like your parser) should *report*, not `exit()`, so the caller can decide. Only `main`, or top-level code, decides to quit. Project 11's "do not call `exit()` from actions" is this rule.

---

## Check yourself

- Read aloud: `int (*ops[4])(int, int)`.
- Why does `qsort`'s comparator take `const void *` instead of `const int *`?
- Give an input for which `return a - b;` sorts wrongly, and say why.
- `parse_positive_int("12abc", &v)`: what should `v` be afterwards if it was 7 before the call?
