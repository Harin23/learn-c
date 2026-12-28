# Module 2.1 — Pointers: Lab Sheet

Checklists for the four labs in [Module 2.1](../../../part-02-memory-core-c/module-02-01-pointers/README.md). Background: [notes.md](notes.md). Project 8 has its own [notes](../../../projects/part-02/08-notes.md).

Each lab's first lines are quoted from the module brief. Items marked *(practice)* were added here; they are not in the module README.

Build everything with `gcc -std=c11 -Wall -Wextra -Wpedantic -g -O0` (or your `-std=c23`; see the [C11 note](../../../projects/part-01/06-notes.md#10--stdc11-and-your-c23-habits)), and run once with `-fsanitize=address,undefined`.

---

## Lab 1: Address and Value Tracing

> Declare `int x = 42` and `int *p = &x`. Print the value of `x`, the address of `x` with `%p` and `(void *)&x`, the value of `p`, and the value of `*p`.

Starter: [pointer_basics_starter.c](lab1-pointer-basics/pointer_basics_starter.c)

- [ ] All four `printf`s filled in. `&x` and `p` print the same address; `x` and `*p` both print 42
- [ ] Every `%p` argument is cast to `(void *)`
- [ ] The starter's last TODO is done: `x` becomes 100 **through `p` only** (no `x =` line)
- [ ] *(practice)* Also print `&p`. Note that it's a different address: the pointer is a variable too
- [ ] *(practice)* Draw the box diagram (notes §1) for your actual addresses. This is a module exit criterion

## Lab 2: Fix the Swap

> Implement `void swap(int *a, int *b)` that exchanges values in caller variables. Verify with GDB that caller variables change.

Starter: [swap_starter.c](lab2-swap/swap_starter.c)

- [ ] Run the starter unchanged first and record the wrong output (this is the Part 1 GDB swap-demo bug)
- [ ] Change the signature **and** the call site (`swap_int(&x, &y)`)
- [ ] GDB: `break swap_int`, `print a` (an address), `print *a`, `up`, `print &x`. The addresses match
- [ ] GDB: `finish`, then `print x` and `print y` in `main`. They're swapped
- [ ] *(practice)* What happens with `swap_int(&x, &x)`? Predict, then run

## Lab 3: String Reverse with Pointers

> Re-implement string reverse using pointer notation instead of array indices. Handle empty strings.

- [ ] No `[]` subscripts in the function: two `char *` that walk toward each other
- [ ] Tested with: `""`, `"a"`, `"ab"` (even), `"abc"` (odd), and a longer string
- [ ] The empty string doesn't compute a pointer *before* the buffer (notes §6, the `s - 1` trap)
- [ ] Called on a `char buf[]`, never on a string literal (notes §5)
- [ ] Clean under `-fsanitize=address,undefined` for every test
- [ ] Compare with your Part 1 index version (`labs/part-01/m1.4-arrays-structs/lab1-reverse-string/reverse_string_starter.c`): same results?

## Lab 4: Array Sum via Pointer Walk

> Write `int array_sum(const int *arr, size_t n)` that walks from `arr` to `arr + n` without subscript notation.

- [ ] Signature exactly as given (`const int *`, `size_t`)
- [ ] The loop compares pointers (`p < arr + n` or `p != end`), not an index
- [ ] `n == 0` returns 0 and reads nothing
- [ ] Tested with negatives and a single element
- [ ] *(practice)* Write one sentence on why `const` is in the parameter, and try writing `*arr = 0;` to see the compiler error

## Module exit criteria (from the README)

- [ ] Can draw a diagram showing `x`, `&x`, `p`, and `*p` for a simple example
- [ ] `swap` works correctly via pointers
- [ ] String reverse works with pointer implementation
- [ ] No crashes on empty string input
- [ ] Pointer toolkit project passes its rubric
- [ ] You never dereference uninitialized or NULL pointers without checking
