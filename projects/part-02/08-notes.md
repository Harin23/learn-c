# Notes — Project 8: Pointer Toolkit

Background for [Project 8](08-pointer-toolkit.md). Most of what it needs is in the [Module 2.1 notes](../../labs/part-02/m2.1-pointers/notes.md). This page maps the rubric to them and covers what's project-specific. The toolkit itself is yours to write.

Runs below used GCC 15.2 on 2026-12-27. Reasoning-only points are marked.

## Where each piece is covered

| API function | Lab | Notes |
|---|---|---|
| `swap_int` | 2.1 Lab 2 | 2.1 §2 |
| `reverse_string` | 2.1 Lab 3 | 2.1 §6 (two pointers, the `s - 1` trap), §5 (no literals) |
| `str_length` | — | 2.1 §6 (walking to `'\0'`) |
| `array_sum` | 2.1 Lab 4 | 2.1 §6 (`p < arr + n`) |
| `array_max` | — | same walk. Start from `*arr` (allowed because `n > 0` is assumed), not from 0 |

## Project-specific points

**`str_length(NULL)` returns 0, and you must document it.** Put the rule in the header comment, where callers read it:

```c
/* Returns the number of chars before '\0'. Returns 0 if s is NULL. */
size_t str_length(const char *s);
```

The pointer form of the length is a subtraction: walk `p` to the `'\0'`, then `return (size_t)(p - s);`. Pointer difference is a `ptrdiff_t` (signed), so the cast to `size_t` keeps `-Wconversion` quiet. (Reasoning. 2.1 §3 ran a pointer subtraction.)

**`array_sum` / `array_max` "assume `n > 0`".** That's a precondition: a programmer error if broken, not a runtime input error. It's a good place for `assert(arr != NULL && n > 0);` (2.4 notes §7). Note in the README that the program aborts there in debug builds.

**"Minimal subscripting"**: inside these functions use `*p`, `p++`, `p < end`. In `main` and in tests, `arr[i]` is fine.

**`main.c` must use a mutable buffer for `"hello"`**: `char word[] = "hello";`, not `char *word = "hello";`. The second one crashed in 2.1 §5.

**Makefile**: reuse your Project 5 Makefile shape. Rename `TARGET`, list `pointer_toolkit.c main.c`, and keep `clean`. Add `-Wpedantic`. Remember the starter specs use `-std=c11` (see the [C11 note](../part-01/06-notes.md#10--stdc11-and-your-c23-habits)).

## Test cases → commands

The spec's five tests make a good table-driven check in `main.c`: print `PASS`/`FAIL` per case, plus empty-string and single-char reverses. Run it once with `-fsanitize=address,undefined`.

## Extension: `copy_string(dst, dst_size, src)`

Same rule as the Part 1 bounded copies: copy at most `dst_size - 1` chars, always write the `'\0'`, and decide what `dst_size == 0` does (it can't even hold the terminator). The 1.4 [Project 5 notes](../part-01/05-notes.md) on `strncpy`/`snprintf` show the pitfalls.
