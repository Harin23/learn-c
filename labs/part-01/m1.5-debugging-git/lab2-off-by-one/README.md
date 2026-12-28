# Lab 1.5.2 — Introduce and Find an Off-by-One Bug

Write a small array program, break it on purpose with an off-by-one error, then use GDB to find the exact line as if you didn't know where it was.

From [Module 1.5](../../../../part-01-programming-foundations/module-01-05-debugging-git/README.md#lab-2-introduce-and-find-an-off-by-one-bug):

> In a small array-processing program, intentionally introduce an off-by-one error. Use GDB to identify the exact line. Fix it. Write a short note on how `bt` and `print` helped.

Background: [notes.md](notes.md).

## What this lab teaches

- What an off-by-one bug looks like in C loops and why C doesn't stop it
- That the bug often **doesn't show up**: the program can print the right answer while reading memory it doesn't own
- Using `break ... if`, `print`, `bt` and `up` to prove exactly which access is out of bounds
- AddressSanitizer as a second tool that names the line for you

## Requirements

Items 1–4 come from the module brief. Items 5–7 were added to practice this module's concepts; they are not in the module README.

### Core (from the module brief)

1. Write a small program that processes an array **in a separate function** (for example sum, max, reverse or copy) and is called from `main`. Use a named size constant, not a bare number.
2. Get it correct first: build with `-Wall -Wextra -g -O0`, run it, and commit or save that version.
3. Introduce **one** off-by-one error (`<=` instead of `<`, starting at 1, `n + 1`, `i - 1`, and so on).
4. Use GDB to find the exact line and the exact index that goes out of bounds. Fix it.

### Practice (added for this lab)

5. Write down what the broken program printed. Was the output visibly wrong, or did it still look right?
6. Rebuild the broken version with `-fsanitize=address` and compare what it reports with what GDB showed you.
7. Rebuild the broken version with `-O2 -Wall` and note whether GCC warns. Does it warn at `-O0`?

## Suggested layout

```
labs/part-01/m1.5-debugging-git/lab2-off-by-one/
├── README.md        (this file)
├── notes.md
├── off_by_one.c     (yours)
└── NOTES-MINE.md    (your write-up, or append it below)
```

## Done when

- [ ] The correct version builds with zero warnings and gives the right output
- [ ] The broken version differs by one character or one token from the correct one
- [ ] You stopped GDB **on the bad iteration** (`break N if i == ...`) and printed the index and the array length
- [ ] Your write-up names the line, the bad index, what `bt` showed (which function, called from where), and what `print` proved
- [ ] You recorded the ASan output for the broken version, and it names the same line
- [ ] The fixed version runs clean under ASan
- [ ] You can explain why an out-of-bounds read can still produce the "correct" answer
