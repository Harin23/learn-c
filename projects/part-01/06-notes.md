# Notes — Project 6: Word Counter CLI

Background for [Project 6](06-word-counter.md). These notes cover what the project needs that earlier labs and projects haven't used yet: `argc`/`argv`, opening files and reporting errors, reading byte by byte, `isspace`, counting words with a state flag, and comparing your output against `wc`. The examples count other things (digit runs, bytes), so `wc_clone.c` is still yours to write.

Every example and output below was compiled and run with GCC 15.2 (`-std=c23 -Wall -Wextra -Wpedantic -Wconversion -fsanitize=address,undefined`) on 2026-12-27, except where a note says it's reasoning only.

## Already covered elsewhere

| Project 6 needs | Done in |
|---|---|
| `int c` + `fgetc`/`getchar` loop until `EOF` | CSV lab (draining an overlong line), Lab 1.2 line counter |
| A flag that remembers "where am I" between iterations | Lab 3 state machine ([notes](../../labs/part-01/m1.4-arrays-structs/lab3-enum-state-machine/notes.md)) |
| Testing with redirected input (`./prog < file`) | Project 5 ([notes](05-notes.md)) |

---

## 1. Command-line arguments: `argc` and `argv`

```c
int main(int argc, char *argv[])
```

- `argc` is the number of words on the command line, **including the program name**.
- `argv[0]` is the program name, `argv[1]` the first argument, and so on. `argv[argc]` is `NULL`.

Ran `./args one "two words" 3`:

```
argc=4
argv[0]="./args"
argv[1]="one"
argv[2]="two words"
argv[3]="3"
```

With no arguments, `argc` is 1. The shell splits on spaces and removes the quotes, so `"two words"` arrives as one argument.

That gives three cases for the project:

| `argc` | Meaning |
|---|---|
| 1 | no filename: read stdin |
| 2 | one filename in `argv[1]` |
| 3 or more | more than one file: usage message (or the multi-file extension) |

## 2. One reading loop for both stdin and files

`stdin` is already a `FILE *`, the same type `fopen` returns. Pick the stream once, and the counting code doesn't need to know where the bytes come from:

```c
FILE *in = stdin;
if (argc == 2) {
    in = fopen(argv[1], "r");
    if (in == NULL) {
        fprintf(stderr, "%s: %s: %s\n", argv[0], argv[1], strerror(errno));
        return 1;
    }
}
/* ... read from `in` ... */
if (in != stdin)
    fclose(in);
```

Ran with a file that doesn't exist:

```
$ ./openfail missing.txt; echo "exit=$?"
./openfail: missing.txt: No such file or directory
exit=1
```

- **Errors go to `stderr`**, not `stdout`. If someone runs `./wc_clone f > out.txt`, the error still shows on screen and doesn't end up in the file.
- **`errno` + `strerror`** (`<errno.h>`, `<string.h>`): when `fopen` fails it sets `errno`, and `strerror(errno)` turns that into text. `perror("prefix")` is the short form: it prints `prefix: <message>` to stderr (man 3 perror).
- **Exit code 1** is what the spec asks for. The shell shows it with `echo $?`. Real `wc` also exits 1 for a missing file (ran: `wc nope.txt` printed `wc: nope.txt: No such file or directory` and `exit=1`).
- Only `fclose` what you opened. Closing `stdin` isn't an error, but it isn't your stream to close.

## 3. Why `c` must be an `int`

`fgetc` returns "the character read as an unsigned char cast to an int or EOF" (man 3 fgetc). That's 257 possible values: the 256 bytes plus `EOF` (−1). A `char` can only hold 256 values, so something has to collide.

Ran the same input through a `char c` loop and an `int c` loop. The input has a `0xFF` byte in the middle:

```
$ printf 'ab\xffcd' | ./charbug
char loop counted 2 bytes        ← stopped early: (char)0xFF == -1 == EOF
$ printf 'ab\xffcd' | ./openfail
5 bytes                          ← int c: correct
```

Text files rarely contain `0xFF`, but binary files and some encodings do. The bug is silent, and `-Wall -Wextra` doesn't catch it here because of the cast. Always use `int c`.

## 4. What is "whitespace"? `isspace`

From `<ctype.h>`. Ran it on every whitespace character:

```
0x20 isspace=1     space
0x09 isspace=1     \t tab
0x0a isspace=1     \n newline
0x0b isspace=1     \v vertical tab
0x0c isspace=1     \f form feed
0x0d isspace=1     \r carriage return
0x78 isspace=0     'x'
```

Use `isspace` instead of writing `c == ' ' || c == '\n'`. That version is easy to get wrong (tabs!), and `wc` uses the full set.

**The rule for `<ctype.h>`:** the argument must be `EOF` "or a value that is representable in the type unsigned char; otherwise, the behavior is undefined. If the argument c is of type char, it must be cast to unsigned char" (man 3 isspace). An `int c` from `fgetc` is already in that range, so it's safe to pass as is. If you ever call it on a `char` from a string, write `isspace((unsigned char)s[i])`.

## 5. Counting "runs" with a state flag

A word is a run of non-whitespace characters. Counting runs means you have to remember one thing between characters: *am I inside a run right now?* That's a two-state machine, like Lab 3 but small enough for a `bool`.

This example counts runs of **digits**, not words:

```c
int c, runs = 0;
bool in_run = false;
while ((c = getchar()) != EOF) {
    if (isdigit(c)) {
        if (!in_run) {          // transition OUTSIDE -> INSIDE: a new run starts
            runs++;
            in_run = true;
        }
    } else {
        in_run = false;         // any non-digit ends the run
    }
}
```

Ran:

| Input | Output | Why |
|---|---|---|
| `ab12c345 6` | 3 | runs `12`, `345`, `6` |
| (empty) | 0 | loop body never runs |
| `99` | 1 | run at the very end, with nothing after it, is still counted |

The trick is to **count on the transition into a run**, not on the way out. Then a run at the end of input (no trailing separator) is counted with no special case. Words work the same way with `isspace` in place of `isdigit`, flipped.

## 6. The three counts and their edge cases

From the spec: line = number of `'\n'` bytes, word = run of non-whitespace, char = total bytes. Real `wc` on edge cases (ran):

| Input (`printf`) | `wc` prints | Lesson |
|---|---|---|
| `'no newline'` | `0 2 10` | a last line with no `\n` is **not** counted as a line |
| `''` | `0 0 0` | empty input |
| `'  a\t\tb \n\n c'` | `2 3 11` | multiple spaces and tabs between words don't create extra words |
| `'caf\xc3\xa9\n'` (café in UTF-8) | `1 1 6` | `-c` counts **bytes**: `é` is 2 bytes. `wc -m` counts characters and gives 5 |

Since the spec says "total bytes", one `chars++` per `fgetc` call is the right model. Don't try to handle UTF-8.

Test files (ran `wc`):

```
$ wc labs/part-01/m1.4-arrays-structs/project6-word-counter/testdata/simple.txt
 2  8 39 labs/part-01/m1.4-arrays-structs/project6-word-counter/testdata/simple.txt
$ wc labs/part-01/m1.4-arrays-structs/project6-word-counter/testdata/multiline.txt
 5 11 57 labs/part-01/m1.4-arrays-structs/project6-word-counter/testdata/multiline.txt
```

`multiline.txt` has a blank line in the middle, which counts as a line but adds no words. Make a few files of your own from the table above too.

## 7. Matching `wc`'s output format

The `wc` on this machine is **uutils coreutils 0.10.0** (the Rust rewrite Ubuntu now ships; `wc --version`). What I saw:

- **Reading stdin:** every count is padded to width 7: `      2       8      39`.
- **Reading a file:** the width is the number of digits in the largest number printed (for one file, usually the byte count): ` 2  8 39 simple.txt`, width 2 because of `39`.

The rubric only checks the **numbers** (`wc -l`, `-w`, `-c`), so a fixed `printf("%7d %7d %7d %s\n", ...)` is fine. Matching the exact width is an optional polish step: you'd need the largest count before printing. I haven't checked whether GNU `wc` on other machines pads exactly the same way.

`printf` refresher: `%7d` right-aligns in 7 columns. For `size_t` counts use `%7zu`. For `long` use `%7ld`.

## 8. Comparing your output with `wc`

Because the spacing may differ, compare the numbers only. `awk` re-prints the fields with single spaces:

```bash
f=labs/part-01/m1.4-arrays-structs/project6-word-counter/testdata/simple.txt
diff <(./wc_clone "$f" | awk '{print $1,$2,$3}') <(wc "$f" | awk '{print $1,$2,$3}') && echo SAME
```

No output from `diff` and `SAME` means they match. Run it for every test file, then for stdin: `./wc_clone < "$f"` vs `wc < "$f"`.

Ran the pipeline with `wc < "$f"` standing in for the clone. Stdin mode and file mode pad differently, but it printed `SAME`. With a fake wrong word count (`2 9 39`), `diff` printed `< 2 9 39` / `> 2 8 39`. So the comparison ignores spacing but still catches a wrong number.

## 9. Typing EOF yourself: Ctrl-D

When you run `./wc_clone` with no file and type, the program sees EOF when you press **Ctrl-D at the start of a line**. Pressed in the middle of a line, Ctrl-D only sends what you've typed so far. Press it twice. man 3 termios (`VEOF`): it "causes the pending tty buffer to be sent … If it is the first character of the line, the read(2) … returns 0, which signifies end-of-file."

## 10. `-std=c11` and your C23 habits

The spec's build line is `gcc -Wall -Wextra -std=c11`. Several things you use don't compile under C11 (all ran):

| You write (C23) | Under `-std=c11` |
|---|---|
| `static constexpr int MAX = 3;` | **error**: `expected ';' before 'int'` |
| `bool` without `#include <stdbool.h>` | **error**: `unknown type name 'bool'` |
| `int a[3] = {};` | warning with `-Wpedantic`: `ISO C forbids empty initializer braces before C23` |

Pick one and say which in your README. Either build with `-std=c23` as you have been, or use `#define`, `<stdbool.h>` and `= {0}` so the spec's command works as written.

---

## Check yourself

- Why is `argc` 1 and not 0 when you pass no arguments?
- What would your program print if `c` were a `char` and the file contained byte `0xFF`?
- Why count a word when it **starts** instead of when it ends?
- A file holds `hello` with no trailing newline. What are its line, word and byte counts?
