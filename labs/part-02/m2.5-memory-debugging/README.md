# Module 2.5 — GDB, Valgrind and C Pitfalls: Lab Sheet

Checklists for the four labs in [Module 2.5](../../../part-02-memory-core-c/module-02-05-gdb-valgrind-pitfalls/README.md). Background: [notes.md](notes.md). Project 12 has its own [notes](../../../projects/part-02/12-notes.md).

**First:** `sudo apt install valgrind`. It isn't installed on this machine yet, and you have to run that yourself.

Each lab's first lines are quoted from the module brief. Items marked *(practice)* were added here.

---

## Lab 1: Valgrind First Run

> Run Valgrind on your dynamic array project from Module 2.2. Fix any leaks or invalid accesses reported.
> `valgrind --leak-check=full --show-leak-kinds=all ./your_program`

- [ ] Built with `-g -O0` (so Valgrind can show line numbers), **without** `-fsanitize`. ASan and Valgrind don't work together (notes §3)
- [ ] Ran with input, not interactively: `echo "1 2 3" | valgrind ... ./darray` and `seq 1000 | valgrind ...`
- [ ] Recorded the `HEAP SUMMARY` and `ERROR SUMMARY` lines from the **first** run, before changing anything
- [ ] Fixed everything reported. The final run shows 0 errors and "All heap blocks were freed"
- [ ] *(practice)* Broke it on purpose once (comment out the `free` in `ia_free`) and read the leak report: which line does it point to, and why that one? (notes §2)
- [ ] *(practice)* Ran the same tests with `-fsanitize=address` and compared what each tool said

## Lab 2: Fix the Leaky Program

> The provided program leaks memory, double-frees, and has a use-after-free. Fix all issues until Valgrind reports **0 errors, 0 leaks**.

Location: [lab2-leaky/](lab2-leaky/). Don't open `BUGS.md` yet. This lab *is* Project 12, so the rubric and `REPORT.md` are in the [project spec](../../../projects/part-02/12-valgrind-fix.md).

- [ ] Built and ran **once without Valgrind** with the test input (`printf 'Alice\nBob\nCarol\n' | ./leaky`). Recorded what happened
- [ ] First Valgrind run saved to a file: `valgrind --leak-check=full --show-leak-kinds=all --log-file=before.txt ./leaky < names.txt`
- [ ] For each error: the error kind, the line it happened on, **and** the lines in "Address … was alloc'd/free'd at" (notes §2)
- [ ] Fixed **one** problem at a time and re-ran after each, saving the logs
- [ ] Wrote down the ownership rule the program *should* follow: who allocates each name, who frees it (2.2 notes §5)
- [ ] Final run: `ERROR SUMMARY: 0 errors` and no leaks. Output still matches the expected greetings
- [ ] At least one bug confirmed with GDB too (project requirement)

## Lab 3: GDB Watchpoint

> Set a hardware watchpoint on a heap variable that gets corrupted. Find the write that overruns a buffer.
> Starter discussion in [buffer_overflow_demo.c](lab3-watchpoint/buffer_overflow_demo.c)

- [ ] **Run the demo as provided first, with input longer than 7 characters.** I ran it with 30 `A`s and **the guard was not corrupted**: its `fgets(buf, sizeof(buf), stdin)` is bounded and only stores 7 characters. The comment calling it an "unbounded read" is wrong. So the demo as provided has nothing for the watchpoint to catch
- [ ] Make a version that really overruns, **on the heap** as the lab says: for example a `malloc`'d struct with a `char` array followed by an `int`, filled by a copy loop with a bad bound (notes §4 shows the method on a different struct)
- [ ] GDB: break after the `malloc`, `watch -l ptr->field`, `continue`. It stops on the exact write. `bt`, `print i`, `print ptr->buf`
- [ ] Recorded the old/new values GDB showed, and the line of the bad write
- [ ] *(practice)* Ran the same program with ASan. Did it report the write **into the neighbouring field**, or only a later write past the end of the block? (notes §4: this difference is why the watchpoint is the right tool here)

## Lab 4: Pitfalls Checklist

> Write a one-page `PITFALLS.md` in your project directory documenting five pitfalls you encountered in Part 2 and how you fixed each.

- [ ] Five **real** ones from your own Part 2 work, not copied from the notes
- [ ] Each entry: what you wrote, the symptom, the tool/message that showed it, the fix, a rule for next time
- [ ] At least one each of: a pointer/array bug, an allocation/ownership bug, something a tool caught that you didn't see by reading
- [ ] Fits on one page

## Module exit criteria (from the README)

- [ ] Leaky program lab: Valgrind reports 0 errors and 0 bytes lost
- [ ] Dynamic array project is Valgrind-clean on test suite
- [ ] You can interpret a Valgrind stack trace to find leak origin
- [ ] GDB watchpoint lab completed
- [ ] `PITFALLS.md` written with five entries
- [ ] Part 2 oral checklist completed confidently (6 questions in the module README)
- [ ] Part 2 exit gate fully satisfied
