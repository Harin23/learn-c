# Module 2.2 — Dynamic Memory: Lab Sheet

Checklists for the four labs in [Module 2.2](../../../part-02-memory-core-c/module-02-02-dynamic-memory/README.md). Background: [notes.md](notes.md). Project 9 has its own [notes](../../../projects/part-02/09-notes.md).

Each lab's first lines are quoted from the module brief. Items marked *(practice)* were added here. Run **every** lab once with `-fsanitize=address,undefined`. ASan also reports leaks when the program exits (notes §7).

---

## Lab 1: Manual Dynamic Array

> Allocate an `int` array of size `n` from user input. Read `n` integers, print them, free memory. Check `malloc` return value before use.

- [ ] `n` read safely (`fgets` + `strtol`, your Project 5 `prompt_int`). Reject negatives, 0 and junk **before** allocating
- [ ] `malloc(n * sizeof *arr)` (the `sizeof *arr` form, notes §2), checked against `NULL`
- [ ] Every exit path after the `malloc` frees it, including "user typed junk on value 3 of 5"
- [ ] *(practice)* Print one element **before** filling it with `malloc`, then the same with `calloc`. Record what you see (notes §3)
- [ ] ASan run shows no leak report

## Lab 2: Grow-on-Demand

> Start with capacity 4. Read integers until EOF, doubling capacity with `realloc` when full. Print count and sum. Free at end.

Starter: [grow_array_starter.c](lab2-grow-array/grow_array_starter.c)

- [ ] The `realloc` result goes into a **temporary** first; on `NULL` the old block is still freed (notes §4)
- [ ] `capacity` is updated only after `realloc` succeeds
- [ ] The starter's second TODO done: `free(data)`
- [ ] Stress test from the exit criteria: `seq 1000 | ./grow` → `count=1000`, and the sum is 500500
- [ ] *(practice)* `seq 100000 | ./grow`. Is the `int` sum still right? (100000·100001/2 > `INT_MAX`.) Explain what you see, then run the UBSan build and read what it reports (2.5 notes §5 shows a signed overflow report)
- [ ] *(practice)* Count how many times `realloc` was called for 1000 inputs. Predict first (notes §4 has the answer for a similar loop)
- [ ] Empty input (`./grow < /dev/null`): prints count 0, no crash, no leak

## Lab 3: strdup Pattern

> Implement `char *str_dup(const char *s)` that allocates and copies a string. Caller frees result.

- [ ] Allocates `strlen(s) + 1` (the `+ 1` is for the `'\0'`: notes §6)
- [ ] Returns `NULL` if `malloc` fails. Decide and **document** what `str_dup(NULL)` does
- [ ] Comment above the function states the ownership rule: "caller must free" (notes §5)
- [ ] Test: change the copy and check that the original is unchanged
- [ ] Test: `str_dup("")` returns a 1-byte allocation that is `""`
- [ ] ASan run with a deliberately missing `free` → see the leak report → put the `free` back

## Lab 4: Allocation Failure Handling

> Simulate failure by requesting an absurdly large block (`SIZE_MAX / 2`). Verify your code prints an error and exits cleanly without crashing.

- [ ] Prints an error to **stderr** (with `strerror(errno)` or `perror`) and returns a non-zero exit code
- [ ] Nothing dereferences the `NULL`
- [ ] Ran it under ASan **with** `ASAN_OPTIONS=allocator_may_return_null=1`. Without that, ASan aborts itself before your check runs (notes §8)
- [ ] *(practice)* Pass the size in a way the compiler can't see (from `argc` or input). Otherwise GCC may warn at compile time (notes §8)

## Module exit criteria (from the README)

- [ ] Every `malloc`/`calloc`/`realloc` has a matching `free` on all code paths
- [ ] Allocation failures handled without dereferencing NULL
- [ ] Grow-on-demand lab passes stress test (1000+ integers)
- [ ] Dynamic array project passes rubric (API implemented, no leaks on happy path)
- [ ] You can explain why `realloc` return value must be assigned carefully
