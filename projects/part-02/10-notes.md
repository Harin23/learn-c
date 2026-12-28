# Notes — Project 10: Stack Frame Visualizer

Background for [Project 10](10-stack-visualizer.md). The concepts are in the [Module 2.3 notes](../../labs/part-02/m2.3-memory-layout/notes.md), and Labs 2.3.1 and 2.3.3 are rehearsals for this project. This page covers the parts that are specific to the report program. The visualizer is yours to write.

Runs below used GCC 15.2 and GDB 17.1 on 2026-12-27.

## Rubric → where it's covered

| Rubric line | Notes |
|---|---|
| Recursive stack addresses | 2.3 §4 (48-byte steps, lower addresses with depth) |
| Heap vs stack shown | 2.3 §1 (`heap_var` vs `&heap_var`) |
| Global/static comparison | 2.3 §1 (`nm` letters, .data vs .bss) |
| Written explanation of direction | 2.3 §4 |
| GDB `info frame` transcript | 2.3 §4 (how to read each line) |

## Project-specific points

**Depth from `argv`**: `run 5` in the spec's GDB exercise means `argv[1] = "5"`. Parse it with `strtol` and the end-pointer checks (2.4 §6), not `atoi`, and fall back to 5 if no argument is given. Cap it at something sane: each frame was 48 bytes in 2.3, and `ulimit -s` was 8 MiB, so the limit is far away, but a typo like `5000000000` shouldn't be accepted.

**Printing the function's address without a warning.** `(void *)show_stack` triggers `ISO C forbids conversion of function pointer to object pointer type [-Wpedantic]` (ran, 2.3 §1). Two forms compiled with **no** warning under `-Wpedantic` and printed the same address (ran):

```c
#include <stdint.h>
printf("0x%jx\n", (uintmax_t)(uintptr_t)show_stack);   // via an integer

void (*fp)(int, int) = show_stack;
void *as_obj;
memcpy(&as_obj, &fp, sizeof as_obj);                     // copy the bits
printf("%p\n", as_obj);
```

The function's address is the same at every depth (there's one copy of the code). That makes a nice contrast in the report with the marker address, which changes every frame.

**Deciding the direction in code.** Comparing two pointers with `<` is only defined inside one array. `&frame_marker` from two different calls aren't in the same array. Converting to `uintptr_t` first is well-defined and does what you mean on Linux (reasoning, the standard). Ran: `(uintptr_t)&a > (uintptr_t)&b` compiled and ran without complaint. So: record the depth-0 and depth-1 addresses (pass the first down as a parameter, or keep it in a `static`), compare them as `uintptr_t`, and print "toward lower addresses" or "toward higher". Then confirm it matches what you see.

**Stable output for the README.** Addresses change every run (ASLR, 2.3 §2). For the README, either paste one run and explain that the *differences* stay the same, or use `setarch -R ./visualizer` so two runs match exactly.

**The GDB exercise.** `break show_stack` stops at **every** call. To reach the deepest one directly: `break show_stack if depth == 5`. And remember 2.3 §4: right at the breakpoint `info locals` can show leftover values, so `next` once first. Paste `bt` (it should show 6 `show_stack` frames plus `main`), `info frame`, and `info locals`. Then `up` and `info frame` again, and point out in your README that "called by frame at" in one frame equals "frame at" of the caller.

**`-g -O0` is required.** At `-O2` GCC may turn the recursion into a loop or keep `frame_marker` in a register. That's reasoning, but it's why the spec requires `-O0`. Taking its address (`&frame_marker`) forces it into memory anyway.

## Extension: the dangling-pointer demo

It's already worked through in 2.3 §3. Note the twist that GCC turns `return &local;` into `return NULL`, so use the indirect form, plus ASan's `detect_stack_use_after_return=1`, to show the real failure.
