# Notes — Project 7: Student Gradebook Capstone

Background for [Project 7](07-gradebook-capstone.md). These notes cover what's new in the capstone: writing a file, parsing numbers out of a CSV line safely, mixing `scanf` and `fgets`, problems in the optional starter, the Makefile `debug` target, and inspecting structs in GDB. The gradebook itself is still yours to write.

Every example and output below was compiled and run with GCC 15.2 and GDB 17.1 on 2026-12-27, except where a note says it's reasoning only. Starter files were tested on a **copy** in a scratch folder. Nothing in `gradebook_starter/` was changed.

Related lab notes: [GDB](../../labs/part-01/m1.5-debugging-git/lab1-buggy-calc/notes.md) · [off-by-one](../../labs/part-01/m1.5-debugging-git/lab2-off-by-one/notes.md) · [Git](../../labs/part-01/m1.5-debugging-git/lab3-git-workflow/notes.md) (Lab 3 *is* the capstone's CSV-load branch).

## Already covered elsewhere

| Capstone needs | Done in |
|---|---|
| Multi-file layout, `.h`/`.c` split, header guards | Lab 1.3 math utils, Project 4 (`stats.h`), Project 5 (`helpers.h`) |
| Makefile with pattern rule and `clean` | Lab 1.3, Projects 4 and 5 |
| Safe line input: `prompt_string`, `prompt_int` (`fgets` + `strtol`, range checks) | Project 5 `helpers.c`. Reusable here for name, ID and the menu choice |
| Splitting a CSV line by hand, bounded copies | CSV lab |
| `typedef enum` + `switch`, enum → name function | Lab 3, Project 5 `get_menu_state` |
| `snprintf`, `strcspn` to strip `'\n'` | Project 5 ([notes](05-notes.md)) |

---

## 1. Problems in the starter's `main.c`

The starter is optional. If you use it, know about these first.

### a) `scanf` then `fgets` skips the next input

`scanf("%d")` (`main.c:37`) reads the number and **leaves the `'\n'` in the input**. The next `fgets` sees that newline straight away and returns an empty line. Ran with input `1\nAlice\n`:

```
choice: name:
choice=1 name=""          ← fgets got only the leftover '\n'
```

So when you add "Add student" (menu 1) and read the name with `fgets`, the name will be empty. Fixes, best first:

1. **Don't use `scanf` at all.** Read the menu choice with your Project 5 `prompt_int` (`fgets` + `strtol`). Then every read consumes a whole line.
2. Or drain the rest of the line after every `scanf`.

### b) Infinite loop at end of input

```c
if (scanf("%d", &choice) != 1) {
    puts("Invalid choice");
    while (getchar() != '\n')     // main.c:39
        ;
```

Ran the starter with `< /dev/null` (empty input) and with `printf 'abc' |` (no newline): **both hung** until `timeout` killed them after 2 seconds (exit code 124). By reading the code (not stepped in GDB): at EOF `scanf` returns `EOF`, and `getchar()` then returns `EOF` forever, never `'\n'`. Same lesson as the CSV lab drain loop:

```c
int c;
while ((c = getchar()) != '\n' && c != EOF)
    ;
```

…and the menu loop must also **stop** when input ends, or it spins on "Invalid choice". This matters for your tests: `./gradebook < test_input.txt` must end by itself.

### c) The list prints the grade as a number

`gradebook.c:71` prints `grade=%d`, so you'd see `grade=1` for a B. Write a `const char *letter_name(LetterGrade g)` with a `switch` that lists all 5 cases (Lab 3 style).

## 2. Saving: `fopen("w")` replaces the file

The spec says "Save should overwrite the file completely". Mode `"w"` does exactly that: "Truncate file to zero length or create text file for writing" (man 3 fopen). Ran: a file containing `101,Alice,...` became just `102,Bob,72` after opening with `"w"` and writing one line.

```c
FILE *f = fopen(path, "w");
if (f == NULL) {
    perror(path);
    return -1;
}
/* fprintf(f, ...) one line per student */
if (fclose(f) != 0) {          // fclose can fail too: the final flush may hit a full disk
    perror("fclose");
    return -1;
}
```

`fprintf(f, ...)` works like `printf` but writes to the file. Write the ID, the name, then each score, separated by commas, with `'\n'` at the end.

### Writing doubles so they load back the same

Ran with `snprintf`, then `strtod` back, then compared with `==`:

| Format | 88.125 written as | Same after reload? |
|---|---|---|
| `%.2f` | `88.12` | **no**: rounded |
| `%g` | `88.125` | yes |
| `%g` on 1/3 | `0.333333` | no: only 6 significant digits |
| `%.17g` on 1/3 | `0.33333333333333331` | yes: 17 digits is always enough for a `double` |

Scores typed by a person (`88`, `92.5`) round-trip fine with `%g`. Use `%.17g` if you want any `double` to survive exactly. Either way, **test** save → load → list and compare.

### A name containing a comma breaks the file

`Smith, Jo` would be saved as `101,Smith, Jo,88`, and the loader would read `Jo` as a score. The simplest rule: reject commas in names when adding (`strchr(name, ',') != NULL`). Say so in your README. (Reasoning: I didn't run this case.)

## 3. Loading: parse numbers with an end pointer, not `strtok`

`strtok` treats several delimiters in a row as one. Ran on `"101,Alice,88,,90"`:

```
tok[0]="101"  tok[1]="Alice"  tok[2]="88"  tok[3]="90"
```

The empty field vanished silently: 3 scores became 2, with no error. That's why you moved away from `strtok` in the CSV lab.

`strtol`/`strtod` tell you **where they stopped** through the `end` pointer. You can use that to step through the fields and to detect junk:

```
strtol("92abc") = 92, rest="abc"      ← a number followed by junk: check *end
strtod("  88.5") = 88.5, rest=""      ← skips leading spaces, used the whole string
```

The pattern, shown on a different format (numbers separated by `;`):

```c
while (*p != '\0') {
    char *end;
    double x = strtod(p, &end);
    if (end == p)                 /* no number here at all */
        return -1;
    /* bounds check before storing x */
    if (*end == ';')       p = end + 1;    /* next field */
    else if (*end == '\0') p = end;        /* done */
    else                   return -1;      /* junk like "7x" */
}
```

Ran it:

| Input | Result |
|---|---|
| `3.5;7;10` | 3 values |
| `3.5;7;;10` | rejected: "bad field at `;10`" |
| `3.5;7x;10` | rejected: junk `x;10` |
| `""` | 0 values |

For the capstone line `id,name,s1,...,sN`: the ID is `strtol` and must be followed by `','`. The name runs up to the next `','` (bounded copy into `MAX_NAME_LEN - 1`, like the CSV lab). Then the scores loop as above. Check that each score is in 0–100 and that `score_count` stays below `MAX_SCORES` **before** you write `scores[score_count]` (off-by-one territory). Note that `3.5;` (trailing separator) passes this loop, so decide whether that's an error.

Read each line with `fgets` into a buffer and strip the `'\n'` with `strcspn`. Reuse the CSV lab's "line too long" check.

### Load replaces, it doesn't add

The starter loads on startup **and** has a "Load" menu option. If load appends without clearing first, loading twice gives you every student twice. In fact `gradebook_add_student` returns `-2` (duplicate ID) for all of them (reasoning from `gradebook.c:28`). Decide: clear first (`gradebook_init`) and then load. Also decide what a missing `gradebook.csv` at startup means. It's normal on first run, so don't print a scary error.

Better still, parse into a **temporary** `Gradebook` and copy it over only if the whole file loaded. Then a broken file can't half-destroy what's in memory.

## 4. Averages and letter grades

- **No scores yet:** the starter handles it (`score_count > 0 ? sum / score_count : 0.0`). Keep that guard. Dividing a double by 0 doesn't crash: it gives `inf` or `nan`, which is worse because it's silent.
- **Display vs comparison:** ran `(89.5 + 90.0) / 2` → printed with `%.1f` as `89.8`, and `avg >= 90.0` is false, so it's a B. Fine. But if you printed `%.0f` you'd show `90` next to a B. Show at least one decimal, or decide to round before grading, and write the rule in the README.
- **Where to keep the grade:** the spec computes it "on add" *and* has a "Compute/update" option, so `letter` is stored in `Student`. After a load it's stale until recomputed, so recompute right after loading (the CSV has no grade column).

## 5. The Makefile `debug` target

The starter has:

```make
debug: CFLAGS += -O0
debug: gradebook
```

`CFLAGS += -O0` only applies while building the `debug` target. The catch, ran:

```
$ make            # builds main.o gradebook.o io.o
$ make debug
make: Nothing to be done for 'debug'.
```

The `.o` files are already up to date, so Make doesn't rebuild them with the new flags. `make clean && make debug` does rebuild them (ran: the compile lines then show `-g -O0`). Write that in your README, or make `debug` depend on `clean`. Since the starter's `CFLAGS` already has `-g` and GCC's default is `-O0`, the two builds are the same here anyway. The target matters once `all` uses `-O2`.

The Makefile also uses `-std=c11`, and your usual C23 features (`constexpr`, `bool` without `<stdbool.h>`, `= {}`) fail or warn there. See [Project 6 notes §10](06-notes.md#10--stdc11-and-your-c23-habits). The module exit criterion says "Capstone builds cleanly with `-Wall -Wextra -std=c11`", so this is a real decision for the capstone, not just style.

## 6. GDB on structs (the spec's GDB requirement)

The spec asks you to break in add or load, `print` a `Student`, and `step`/`next`. With a small test program (`add(&s, "Alice", 101)`, not your code), ran:

```
(gdb) break add
(gdb) run < in.txt                 ← stdin from a file, so you don't retype each time
Breakpoint 1, add (s=0x7fffffffcad0, name=0x7fffffffcb40 "Alice", id=101) at stu.c:6
(gdb) finish
(gdb) print s
$2 = {name = "Alice\000\000\000...", id = 101, scores = {88, 92, 0, 0, 0, 0, 0, 0, 0, 0}, score_count = 2, letter = GRADE_B}
(gdb) print s.scores[0]@s.score_count     ← only the scores that are in use
$3 = {88, 92}
(gdb) print s.letter
$4 = GRADE_B                               ← GDB shows enum names, not numbers
(gdb) set print pretty on
(gdb) print s
$5 = {
  name = "Alice\000\000...",
  id = 101,
  scores = {88, 92, 0, 0, 0, 0, 0, 0, 0, 0},
  score_count = 2,
  letter = GRADE_B
}
(gdb) ptype Student                        ← the struct's layout
```

- Through a pointer (inside `gradebook_add_student`, `s` is `const Student *`): use `print *s` and `print s->scores[0]@s->score_count`.
- The whole book: `print gb->count`, `print gb->students[0]`, `print gb->students[1].name`.
- The `\000\000...` in `name` is the rest of the 64-byte buffer, all zeros: the terminator plus padding. A quick visual check that your bounded copy terminated the string.

For the README, write down the commands you ran, what you were checking, and what you learned. For example: "break io_load_csv, next through the parse loop, print *s after each line, caught score_count going to 11 on a long line".

## 7. Test cases → how to run them

| Spec test | How to make it repeatable |
|---|---|
| 1. Add two, list | Write the keystrokes into `tests/add_two.txt`, run `./gradebook < tests/add_two.txt` (needs §1b fixed) |
| 2. Save, quit, restart, load | Run one input file that adds and saves, then a second that only lists. Compare the output |
| 3. Edit CSV by hand, load | Edit `gradebook.csv`, add a bad line on purpose too (`103,Bob,abc`), and check it's rejected cleanly |
| 4. Duplicate ID | Add ID 101 twice. Expect an error message and `list` still showing the first |
| 5. Clean build | `make clean && make 2>&1 \| grep -c warning` → `0` |

Also build once with `-fsanitize=address,undefined` and run all of the above. This catches what the eye misses in the CSV parser.

## 8. Suggested commit sequence (from the spec), mapped to the labs

1. Scaffold: `.gitignore`, `Makefile`, headers, empty menu (Git lab item 6)
2. Add student + show by ID
3. CSV save
4. `feature/csv-load` branch → CSV load in 2+ commits → merge (Git lab)
5. Letter grade names, recompute after load
6. README: build/run, the CSV format and its rules (no commas in names), the GDB session

That's 6+ meaningful commits. The exit criterion is "at least 5 logical commits with clear messages".

---

## Check yourself (Part 1 oral checklist overlap)

- Why does `fgets` return an empty string right after `scanf("%d")`?
- Why can `"w"` mode lose data if the program crashes halfway through saving, and what would a safer save look like? (Hint: write to a temp file, then `rename`.)
- How do you set a breakpoint and inspect a variable in GDB? (Oral checklist Q5)
- What's the difference between `git add` and `git commit`? (Q6)
