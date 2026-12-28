# Notes — Project 15: Job Queue

Background for [Project 15](15-job-queue.md). Both queue designs are in the [Module 3.1 notes](../../labs/part-03/m3.1-lists-stacks-queues/notes.md) §9. This page covers choosing one, and the input problems in the starter's `main.c`. `queue.c` is yours to write.

Runs below used GCC 15.2 on 2026-12-27. To test `main.c` by itself, I put a throwaway queue behind the same `queue.h`. Reasoning-only points are marked.

## Rubric → where it's covered

| Rubric line | Notes |
|---|---|
| FIFO order preserved | 3.1 §9 |
| Enqueue/dequeue O(1) amortized | below |
| All commands work | below: `enqueue` trusts its input |
| Empty dequeue handled | `queue_dequeue` returns -1 and leaves `*out` alone |
| Valgrind-clean | 3.1 §6, including `quit` with jobs still waiting |
| Zero warnings | the starter has none at `-O0`, but one at `-O2` (below) |

## Linked or ring buffer?

| | Linked with `tail` | Ring buffer |
|---|---|---|
| enqueue / dequeue | O(1) / O(1) | amortized O(1) if it grows / O(1) |
| `malloc` calls | one per job | only when growing |
| full? | only when memory runs out | decide: refuse (-1) or grow |
| the hard part | resetting `tail` when the last job leaves | wrapping, and growing while wrapped |

Both meet the rubric. "Amortized" in the rubric allows for a ring that sometimes grows, because doubling keeps the average constant (2.2 notes §4). If you did the list in Project 13, the ring teaches you more.

What fails the O(1) line: an array where dequeue shifts everything down, or a linked list without `tail`.

## Jobs are copied, not shared

`queue_enqueue(Queue *q, const Job *job)` takes a pointer, but the queue must store a **copy**. `main` reuses a local `Job` that's gone after each command, so a stored pointer would dangle (2.3 notes §3).

Struct assignment copies everything, including the `label` array. Ran: after `Job b = a;`, changing `a.label` left `b.label` as `alpha`. `sizeof(Job)` was 36. No `strcpy` needed, and no separate `free` for the label, because it's inside the struct.

## What the starter's `main.c` does with odd input

The spec's test script works once the queue does (ran: job 1, job 2, `size=0`). The rest is less good. All ran:

| Input | Result |
|---|---|
| `enqueue abc backup` | a garbage job is queued: `Processing job 16777216:` with an empty label |
| `enqueue 7 nightly backup` | label is `nightly`; `backup` gets read as the next command and silently ignored |
| `enqueue 7 aaaaaaaaaabbbbbbbbbbccccccccccddddddddddd` | label cut to 31 characters; the rest is read as a command and ignored |
| `bogus` | silently ignored |

**The first is the serious one.** `scanf("%d %31s", ...)` stops at `abc` and returns 0, so `job` is never filled in, and the uninitialized struct is queued anyway. The number is whatever was in memory, so yours will differ. The compiler does notice, but only with `-O2` here:

```
warning: ignoring return value of 'scanf' declared with attribute 'warn_unused_result' [-Wunused-result]
```

The fix is to check that it returned 2. Then you also have to deal with what's left on the line, which is why reading **a whole line with `fgets`** and parsing that is cleaner: a bad line gets thrown away as a unit. It's the approach from Projects 5 and 7. `sscanf(line, "enqueue %d %31s", ...)` works on a line you've already read, or use `strtol` as before.

Also print an error for unknown commands, and check what `queue_enqueue` returns: the starter ignores it.

## Memory

`quit` with jobs still queued is the leak test, because `queue_destroy` has to free jobs nobody processed. Test it directly:

```bash
printf 'enqueue 1 a\nenqueue 2 b\nenqueue 3 c\nquit\n' | LSAN_OPTIONS=use_stacks=0 ./jobqueue_asan
```

Note that the starter's `struct Queue` has only `size`. Any field you add must also be set in `queue_create`.

## Testing

| Test | Catches |
|---|---|
| the spec's script | basic FIFO |
| `process` on an empty queue → `Queue empty` | missing empty check |
| enqueue 1, process, enqueue 2, process | stale `tail` after emptying (3.1 §7) |
| ring: fill it, process 2, add 2, process all | wrapping |
| ring that grows: process 2, add until it grows, process all | growing while wrapped (3.1 §9) |
| 1000 enqueues, then 1000 processes, ids in order | both |

Generate the last one with `seq`:

```bash
{ seq 1000 | sed 's/.*/enqueue & job/'; yes process | head -n 1000; echo status; } | ./jobqueue | tail -n 2
```

The last two lines should be `Processing job 1000: job` and `size=0`.

## Extension: priority queue

Sorted insert is the loop from 3.1 §4. Enqueue becomes O(n) and dequeue stays O(1). For jobs with equal priority, keep arrival order: whether you compare with `<` or `<=` decides whether a new job goes before or after its equals. A heap makes both operations O(log n). (Reasoning.)
