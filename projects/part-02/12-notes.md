# Notes — Project 12: Fix Memory Leaks with Valgrind

Background for [Project 12](12-valgrind-fix.md), which is the same work as Lab 2.5.2. The tools are in the [Module 2.5 notes](../../labs/part-02/m2.5-memory-debugging/notes.md). This page is about working method and the report. It doesn't name the bugs in `leaky.c`.

What I checked on 2026-12-27: `leaky.c` compiles with **0 warnings** under `-std=c11 -Wall -Wextra -g`, so the compiler gives you no hints here. Everything has to come from running it. Valgrind isn't installed on this machine (`sudo apt install valgrind`), so I haven't seen its report for `leaky`.

## Method: one category at a time

1. **Save the "before" state.** Make a `names.txt` with `Alice`, `Bob`, `Carol` on separate lines. Then:
   ```bash
   ./leaky < names.txt > before-output.txt 2>&1; echo "exit=$?" >> before-output.txt
   valgrind --leak-check=full --show-leak-kinds=all --log-file=before-valgrind.txt ./leaky < names.txt
   ```
   Record the `ERROR SUMMARY` and `LEAK SUMMARY` lines from `before-valgrind.txt` in `REPORT.md`.
2. **Errors before leaks.** Fix invalid reads/writes/frees first. A leak count measured while the program is still corrupting memory isn't reliable.
3. **For each error**, read all of its stack traces (2.5 notes §2): *where* it happened, and for freed memory, *where it was freed* and *where it was allocated*. The fix is often at the free site, not where the error happened.
4. **Decide ownership before changing a `free`.** The comments in `leaky.c` state an intended ownership ("Takes ownership of name pointer — does not copy"). Write down, for each allocation: who creates it, who owns it after each hand-off, and who frees it. A correct fix makes the code match that model. A wrong one moves the bug somewhere else.
5. **Re-run after every single fix** and save each log (`after-1.txt`, ...). The report's before/after analysis comes straight from these logs.
6. **Check behavior too**: the output must still match the expected greetings and `Processed 3 names.`

## The GDB requirement

"At least one bug fixed with GDB assistance (breakpoint or watchpoint)". Good uses here:

- `break free` (yes, you can break on a library function) with `bt` at each stop, to see **every** place a pointer gets freed, and from where. Comparing the `p` argument (`info registers rdi` on x86-64, or `up` + `print`) across stops shows the same address being freed twice. (Reasoning. I didn't run this on `leaky`.)
- A breakpoint in the print loop with `print list->names[i]`, to see what a name looks like after its memory was freed.

## REPORT.md shape

```markdown
## Before
ERROR SUMMARY: N errors from M contexts      (paste)
LEAK SUMMARY: ...                            (paste)

## Bug 1: <kind, e.g. invalid read>
- Valgrind said: <the message + the key trace lines, with file:line>
- Cause: <one or two sentences, in terms of ownership>
- Fix: <what changed, file:line>
- After: <the summary line from the next run>

## Bug 2 ...

## GDB session
<commands and what they showed>

## After
ERROR SUMMARY: 0 errors from 0 contexts
All heap blocks were freed -- no leaks are possible
```

## Extension: ASan comparison

`gcc -std=c11 -g -fsanitize=address -o leaky_asan leaky.c`, run on the **original** code, then compare. Two things to look for, from 2.5 notes §3: ASan stops at the **first** error, while Valgrind reports all of them in one run. And ASan's leak report only appears if the program gets as far as exiting normally.
