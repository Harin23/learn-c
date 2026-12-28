# Notes — Project 9: Dynamic Array (Stretchy Buffer)

Background for [Project 9](09-dynamic-array.md). The core ideas are in the [Module 2.2 notes](../../labs/part-02/m2.2-dynamic-memory/notes.md), and Lab 2.2.2 (grow-on-demand) is the same algorithm without a struct around it. This page covers the API design points. `darray.c` is yours to write.

Runs below used GCC 15.2 on 2026-12-27. Man page quotes are from this machine. Reasoning-only points are marked.

## Rubric → where it's covered

| Rubric line | Notes |
|---|---|
| Append with geometric growth | 2.2 §4 (doubling: 8 reallocs for 1000 items from capacity 4) |
| All allocation failures handled | 2.2 §4 (`tmp` pattern), §8 (testing failure) |
| `ia_get` bounds checking | below |
| `ia_free` idempotent / no double free | below, 2.2 §7 |
| No leaks (Valgrind) | 2.5 §2. Until Valgrind is installed, use ASan's leak check (2.2 §5) |

## Design points

**Starting from nothing.** The starter's `ia_init` sets `data = NULL, capacity = 0`. Two facts make that work without special cases: `realloc(NULL, size)` "is equivalent to malloc(size)" (man 3 realloc; ran: returns non-NULL), and `free(NULL)` does nothing. The only special case is the growth rule: `capacity * 2` of 0 is 0, so the first growth must jump to 4 or 8.

**Growth overflow** (defensive, worth one `if`): `new_cap * sizeof(int)` can wrap around. Ran: with `cap = SIZE_MAX / 2 + 1`, `cap * 2 * sizeof(int)` computed to **0**. Check `cap > SIZE_MAX / 2 / sizeof *a->data` before doubling and return -1. (`reallocarray(p, n, size)` does this check for you on glibc, per man 3 realloc. It isn't in C11, though.)

**Update the struct only after success.** On a failed `realloc` the array must be exactly as it was: same `data`, `size`, `capacity`. "-1 on alloc failure" then means "nothing changed", which is easy for callers to handle.

**`ia_get` bounds check.** Valid indexes are `0` to `size - 1`, so reject `index >= a->size`. Because `size_t` is unsigned, a "negative" index passed in shows up as a huge number and fails the same test. Write `*out` only on success (2.4 §6).

**`ia_free` idempotent.** "Safe to call on zeroed struct; leave in valid empty state" means: free `data`, then set `data = NULL, size = 0, capacity = 0`. A second `ia_free` is then `free(NULL)`, a no-op. After it the array is usable again, which covers spec test 4 ("`ia_free` then `ia_init` again — works").

**`const` correctness.** `ia_get` and `ia_length` take `const IntArray *` in the starter. Keep that: they promise not to modify.

**Never hand out `&a->data[i]` across an append.** The block can move (2.2 §4: under ASan it moved on every growth). This matters in Part 3, where structures are built on this one.

## Testing

| Spec test | Command |
|---|---|
| 1. 1000 values retrievable | `seq 1000 \| ./darray`. Check the count, and that every `ia_get(i)` equals `i + 1` (add a test in `test_main.c`) |
| 2. Out-of-range `ia_get` returns -1 | `ia_get(&a, ia_length(&a), &v)` and `ia_get(&a, (size_t)-1, &v)` |
| 3. Valgrind: 0 leaks | `echo "1 2 3" \| valgrind --leak-check=full ./darray`. Until installed: build with `-fsanitize=address` and check that no leak report appears |
| 4. free then init again | append, `ia_free`, `ia_free` again, `ia_init`, append, check |

`main.c` in the starter reads with `scanf("%d")` until it fails. `echo "1 2 3"` and `seq 1000` both work for that, because `%d` skips spaces and newlines. Input like `1 2 x 3` stops at `x`. Fine for this project; just document it.

The spec's example prints `1 2 3 4 5 (count: 5)` while the starter prints `count=` first. Pick one format and say which in your README.

## Extensions

`ia_pop(a, &out)` (returns -1 on empty), `ia_reserve(a, n)` (grow to at least `n` at once, using the same overflow check), and `ia_sort`, which is `qsort` with the comparator from 2.4 §5 (don't use `a - b`).
