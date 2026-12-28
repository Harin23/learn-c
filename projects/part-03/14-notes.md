# Notes — Project 14: RPN Calculator

Background for [Project 14](14-rpn-calculator.md). The stack itself is in the [Module 3.1 notes](../../labs/part-03/m3.1-lists-stacks-queues/notes.md) §8. This page is mostly about `main.c`, because **the starter's `main.c` doesn't meet the spec yet**. The fixes are yours to write.

Runs below used GCC 15.2 on 2026-12-27. To test `main.c` by itself, I put a throwaway array stack behind the same `stack.h`.

## Rubric → where it's covered

| Rubric line | Notes |
|---|---|
| Stack ADT correct | 3.1 §8 |
| Four operators correct | below, plus the `int` limits |
| Operand order for `-` and `/` | below |
| Error handling (empty stack, div zero) | below: the starter gets div zero wrong |
| Valgrind-clean | 3.1 §6, on the **error** paths too |

## How RPN works

Numbers get pushed. An operator pops two, and pushes the result. `3 4 + 2 *`:

```
token   stack (top on the right)
3       3
4       3 4
+       7            popped 4, then 3
2       7 2
*       14           popped 2, then 7
```

There are no parentheses and no precedence rules, because the order of the tokens already says it all.

**Operand order:** the first pop is the **right** operand. For `10 4 -`, the first pop gives 4 and the second gives 10, and the answer is `10 - 4`. The starter does this correctly (`pop &b`, then `pop &a`, then `a op b`): ran, `10 4 -` gives 6. `+` and `*` can't show you this bug, so always test with `-` or `/`.

## What the starter's `main.c` does today

Ran, with a working stack behind it:

| Input | Spec wants | Starter does |
|---|---|---|
| `3`, `4`, `+` on separate lines | 7 | 7 ✓ |
| `3 4 + 2 *` on one line | 14 | **3**, exit 0 |
| `4`, `0`, `/` | error, exit 1 | **0**, exit 0 |
| `3`, `+` | error, exit 1 | `stack underflow`, exit 1 ✓ |
| `abc` | not specified | 0, exit 0 |
| `3`, `4` (no operator) | not specified | 4, exit 0 |
| `-5` as the last line, no newline at the end | -5 | **`stack underflow`**, exit 1 |

With the unmodified starter stack, every push fails, so even `3 4 +` prints `stack underflow` (ran). Get the stack working first.

**One line gives 3** because the code handles one *line* at a time, and `atoi("3 4 + 2 *\n")` reads `3` and stops. You need to split the input into *tokens*.

**Division by zero gives 0** because `apply_op` returns 0 for it. That looks like a real answer. It needs a separate error status: the `safe_div` problem from the 2.4 notes §6.

**`-5` breaks** because the operator test is "starts with `-`, and `strlen(line) <= 2`". `"-5\n"` is 3 long and works. `"-5"` without the newline is 2 long, so it counts as an operator. An operator token is exactly one character: test that the *second* character is `'\0'`.

## Reading tokens

`scanf("%31s", tok)` skips spaces, tabs and newlines, so it reads both input styles with the same code. Ran a small version on `"3 4 +\n2\t*\n\n9"`:

```
[3][4][+][2][*][9]
```

Two things to know:

- **It can't see a blank line** (note that the 9 was still read). The spec ends input at "EOF or blank line". If you want the blank line to work, read lines with `fgets` and split each one into tokens.
- **Long tokens get cut in two.** With `%7s`, `12345678901` came out as `[1234567][8901]`: two wrong numbers and no error. Use a buffer longer than any valid `int`. A token that fills it completely is suspect.

If you split lines yourself: `strchr("+-*/", c)` is **also true for `c == '\0'`** (ran), because `strchr` counts the terminator as part of the string. An empty token would look like an operator.

## Checking numbers

man 3 atoi: "atoi() does not detect errors". Ran: `abc` became 0 and `99999999999` became `1215752191`. Use `strtol` with the end-pointer and range checks (2.4 notes §6). Anything that is neither an operator nor a clean number is an error.

## `int` limits

| Input | Ran |
|---|---|
| `2147483647 1 +` | printed `-2147483648`; UBSan: `signed integer overflow` |
| `-2147483648 -1 /` | **crashed**, exit 136 (SIGFPE); UBSan: `division of -2147483648 by -1 cannot be represented in type 'int'` |

The second is a surprise: division can overflow too, and x86 traps on it. The spec doesn't ask for this. But a calculator that input can crash isn't finished, so add a check next to the one for zero. Doing the arithmetic in `long long` and range-checking before you push covers all four operators. (Reasoning.)

## Errors and cleanup

Every `return 1` needs `stack_destroy(s)` first. The starter does it in one place, and you're about to add more error exits. Either repeat it each time, or use one cleanup spot at the end. Then run the leak check on *failing* input, since that's where it gets forgotten:

```bash
printf '1 2 3 4 0 /' | LSAN_OPTIONS=use_stacks=0 ./rpn_asan
```

Print errors to `stderr`, and also check what `stack_push` returns: the starter ignores it.

**Leftovers:** what should `3 4` print? A valid expression leaves exactly one value. Treating more than one as an error catches typos. Decide, and document it.

## Test cases

The spec's four, plus: `10 4 -` → 6, `7 2 /` → 3, `-7 2 /` → -3 (truncates toward zero), `-5` with and without a final newline, `+` alone, empty input, `3 abc +`, and `2147483648`. Check the exit status too: `echo $?`.
