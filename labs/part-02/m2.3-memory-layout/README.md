# Module 2.3 — Memory Layout: Lab Sheet

Checklists for the four labs in [Module 2.3](../../../part-02-memory-core-c/module-02-03-stack-heap-layout/README.md). Background: [notes.md](notes.md). Project 10 has its own [notes](../../../projects/part-02/10-notes.md).

Each lab's first lines are quoted from the module brief. Items marked *(practice)* were added here. Build these labs with `-g -O0`: optimization can move or remove the variables you're trying to look at.

---

## Lab 1: Where Do Variables Live?

> Write a program with a global variable, a function-local automatic variable, a `static` local variable, and a heap variable from `malloc`. Print addresses of each. Run multiple times — which addresses change?

Starter: [memory_addresses_starter.c](lab1-memory-addresses/memory_addresses_starter.c)

- [ ] The starter's TODO done: `global_counter`, `static_var`, `main_local`, `heap_var` all printed with `%p` and `(void *)`
- [ ] Careful with `heap_var`: print the pointer's *value* (the heap address), not `&heap_var` (that's a stack address). *(practice)* Print both and label them
- [ ] Ran it 3+ times and wrote down which addresses changed and which kept the same low digits (notes §2)
- [ ] *(practice)* Ran it under `setarch -R` twice and explained why the addresses are now identical
- [ ] *(practice)* Sorted the addresses low → high and matched them to the notes §1 diagram
- [ ] *(practice)* `nm ./your_program | grep -E 'global_counter|static_var'`. What letter does each get, and why (notes §1)?

## Lab 2: Dangling Pointer Demonstration

> Write a function that incorrectly returns `int *get_dangling(void)` returning address of a local. Call it, print `*result` — observe garbage or crash. Fix by returning via parameter or heap allocation.

- [ ] Wrote it the direct way (`return &local;`) first. Recorded GCC's warning **and** what the pointer value was at run time (notes §3: it may not be what you expect)
- [ ] Wrote it the indirect way (copy the address into a pointer variable, return that). Printed `*result`, then called **another** function, then printed `*result` again
- [ ] Ran the indirect version with ASan and `ASAN_OPTIONS=detect_stack_use_after_return=1`. Recorded the error name
- [ ] Fix 1: an out-parameter (`void get_value(int *out)`)
- [ ] Fix 2: heap (`malloc`, caller frees). Wrote the ownership comment
- [ ] Wrote one sentence: why "it printed the right value" proves nothing

## Lab 3: Stack Depth

> Write recursive `void depth(int n)` that prints address of a local `int frame`. Observe address direction as depth increases.

- [ ] Has a base case and stops on its own
- [ ] Printed the address at each depth. Computed the **difference** between consecutive addresses (that's the frame size)
- [ ] Wrote down the direction: do addresses go down or up with depth?
- [ ] GDB: `break depth if n == <deepest>`, then `bt` and `info locals`. This is a module exit criterion
- [ ] *(practice)* Add a `char pad[200]` local and see whether the step between frames grows by about 200
- [ ] *(practice)* Make it infinite on purpose, once. Record the crash and `ulimit -s` (notes §5)

## Lab 4: Frame Layout Sketch

> Pick a two-function call chain from your code. Draw on paper: caller frame, callee frame, where parameters and return address live. Compare to GDB `info frame` output.

- [ ] Picked a chain (Lab 3's `depth` calling itself, or `main` → a helper)
- [ ] Sketch shows: high addresses at the top, caller frame above callee, the return address, the saved `rbp`, the locals
- [ ] Ran `info frame` in **both** frames (`up`/`down`) and labeled your sketch with the real addresses (notes §4 shows how to read it)
- [ ] Explained "called by frame at" / "caller of frame at" in your own words
- [ ] Noted that on x86-64 the first arguments travel in registers, not on the stack, so `Arglist at` doesn't mean they were pushed (notes §4)

## Module exit criteria (from the README)

- [ ] Can explain why returning a pointer to a local variable is wrong
- [ ] Can identify stack vs heap allocation in a given code snippet
- [ ] Stack visualizer project prints meaningful frame address progression
- [ ] Used GDB `bt` and `info locals` on recursive function at least once
- [ ] You can sketch a stack with two nested function calls
