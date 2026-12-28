# Module 2.4 — Function Pointers and Errors: Lab Sheet

Checklists for the four labs in [Module 2.4](../../../part-02-memory-core-c/module-02-04-function-pointers-errors/README.md). Background: [notes.md](notes.md). Project 11 has its own [notes](../../../projects/part-02/11-notes.md).

Each lab's first lines are quoted from the module brief. Items marked *(practice)* were added here.

---

## Lab 1: Calculator with Function Pointers

> Define `typedef int (*BinOp)(int, int)` and implement `add`, `sub`, `mul`, `safe_div`. Select operation via function pointer array.

Starter: [fn_ptr_calc_starter.c](lab1-fn-ptr-calc/fn_ptr_calc_starter.c)

- [ ] `ops[]` filled in. All four choices give the right answer for `a = 20, b = 4`
- [ ] The bounds check before `ops[choice](a, b)` stays. Try `choice = 4` and `-1`
- [ ] *(practice)* Replace the bare indexes with an `enum { OP_ADD, ..., OP_COUNT }`, and size **both** arrays with `OP_COUNT` using designated initializers (notes §3). Then the label and the function can't get out of step
- [ ] *(practice)* `safe_div` returns 0 for `b == 0`, which looks like a real answer. Note why that's a problem, and fix it in Lab 3 style (status return + out-parameter)
- [ ] *(practice)* Assign a function with the wrong signature to a `BinOp` and record the compiler error (notes §2)

## Lab 2: Apply to Array

> Write `void map_int(int *arr, size_t n, int (*fn)(int))` that applies `fn` to each element in place.

- [ ] Signature exactly as given. Then add a `typedef` for the callback type and use it
- [ ] At least two callbacks (exit criterion): for example `double_it` and `negate`
- [ ] `n == 0` does nothing. Decide and document whether `fn == NULL` is allowed
- [ ] *(practice)* Compose them: `map_int(a, n, double_it); map_int(a, n, negate);` and check the result
- [ ] *(practice)* Why can't a callback with only an `int` parameter "add 5" without hard-coding the 5? Read notes §4 (context pointer)

## Lab 3: Error Code API

> Implement `ParseResult parse_positive_int(const char *s, int *out);` with `PARSE_OK`, `PARSE_EMPTY`, `PARSE_INVALID`, `PARSE_OVERFLOW`. Test with valid input, empty string, `"abc"`, and out-of-range values.

- [ ] Uses `strtol` with an `end` pointer and `errno` (notes §6). No `atoi`
- [ ] `*out` is written **only** on `PARSE_OK`
- [ ] Decide and document: is `0` positive? Are `"-5"`, `" 7"` and `"12abc"` invalid?
- [ ] Out of range covers both "too big for `long`" (`ERANGE`) **and** "fits in `long` but not `int`" (> `INT_MAX`)
- [ ] A table-driven test: an array of `{input, expected_result, expected_value}` and one loop checking them all
- [ ] Distinct codes for distinct failures (exit criterion). Print the code's **name** with a `switch`-based `to_string`

## Lab 4: qsort Preview

> Read `man 3 qsort`. Sort an `int` array using `qsort` and a compare function `int_cmp`. Understand why the compare function signature uses `const void *`.

- [ ] `int_cmp` casts each `const void *` to `const int *` and compares. It does **not** return `a - b` (notes §5 shows why)
- [ ] Test array includes `INT_MIN`, `INT_MAX`, duplicates and negatives
- [ ] *(practice)* A descending comparator, without writing the comparison logic a second time
- [ ] *(practice)* Sort an array of structs by one field (for example your Project 5 `Contact` by age)
- [ ] Write 2–3 sentences: why `void *`? (`qsort` was written once, for every type)

## Module exit criteria (from the README)

- [ ] Function pointer calculator dispatches correctly
- [ ] `map_int` works with at least two different callback functions
- [ ] Parse API returns distinct codes for distinct failures
- [ ] Callback menu project passes rubric
- [ ] You can read `typedef ... (*name)(...)` without confusion
