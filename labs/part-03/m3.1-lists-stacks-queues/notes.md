# Notes — Module 3.1: Linked Lists, Stacks, and Queues

Background for the [module README](../../../part-03-data-structures-algorithms/module-03-01-lists-stacks-queues/README.md) and its four labs. The examples use a list of temperature readings (`double`) and a ring of `char`s, so `list.c`, `stack.c` and `queue.c` are still yours. Deleting from the middle and the ring buffer functions are explained but not written out.

Every example and output below was compiled and run with GCC 15.2 (`-std=c11 -Wall -Wextra -Wpedantic -g -O0`, `-fsanitize=address,undefined` where noted) on 2026-12-27, except where a note says it's reasoning only. **Valgrind isn't installed here** (`sudo apt install valgrind` needs you), and §6 shows why that matters more in this module than before.

---

## 1. A node, and a list built by hand

```c
typedef struct Reading {
	double temp;
	struct Reading *next;      // must say "struct Reading": the typedef name doesn't exist yet
} Reading;
```

A struct can't contain itself (it would be infinitely big), but it can contain a *pointer* to its own type, because every object pointer here is 8 bytes.

A list needs no `malloc` to exist. Three locals, linked by hand:

```c
Reading c = { 21.5, NULL };
Reading b = { 19.0, &c };
Reading a = { 18.2, &b };
Reading *head = &a;

for (Reading *p = head; p != NULL; p = p->next)
	printf("%.1f ", p->temp);          // 18.2 19.0 21.5   (ran)
```

```
head ──► [18.2 | ●]──► [19.0 | ●]──► [21.5 | NULL]
```

- The list *is* the `head` pointer. An empty list is `head == NULL`, and the loop above already handles it: zero iterations.
- `NULL` in the last `next` is the terminator, like `'\0'` in a string.
- Real lists use `malloc` for each node because nodes must outlive the function that adds them (2.3 notes).

**Size:** `sizeof(Reading)` was 16. A node holding an `int` was *also* 16: 4 for the `int`, 4 padding, 8 for the pointer. An `int` array uses 4 bytes per element.

## 2. Prepend: order matters

Two pointers change. Do them in this order:

```
1. n->next = head;     n ──► [old first] ──► ...      (nothing lost yet)
2. head = n;           head ──► n ──► [old first] ──► ...
```

Swapped, the old list is lost. Ran with `head = n; n->next = head;`:

```
17.0 17.0 17.0 17.0 17.0 (stopped by hand)
```

The new node points at itself, so walking the list never ends. **Rule: link the new node in before you move the pointer that holds the old list.**

## 3. Who can change `head`?

`head` is a pointer, and C passes pointers by value (2.1 notes). A function that receives `Reading *head` can change the *nodes*, but not the caller's `head`:

```c
static void push_bad(Reading *head, double t)
{
	...
	n->next = head;
	head = n;              // changes the local copy only
}
```

Ran: `after push_bad: still NULL`, and ASan reported the node as a leak (`Direct leak of 16 byte(s)`). There are two fixes:

| Fix | Signature | Used where |
|---|---|---|
| pass the address of `head` | `int push_ok(Reading **head, double t)`, sets `*head = n` | small programs |
| wrap `head` in a struct, pass a pointer to the struct | `int list_prepend(List *list, int value)`, sets `list->head = n` | **your labs** |

Wrapping it in a struct also gives you somewhere to keep `tail` and `length`.

### Opaque types

`list.h` only says `typedef struct List List;`. The fields are defined in `list.c`, so `main.c` can hold a `List *` but can't look inside. Ran, from a file that includes only `list.h`:

```
error: invalid use of incomplete typedef 'List'      ← l->head = NULL;
error: storage size of 'x' isn't known               ← List x;
```

That's on purpose. Callers can't depend on the inside, so you can add a `tail` later and `main.c` doesn't change. It's also why `list_create` exists: only `list.c` knows how big a `List` is.

## 4. Insert and delete in the middle

To insert or delete at a spot, you change the pointer that points **to** that spot, which lives in the node *before* it.

```
delete 19.0:

before   [18.2 | ●]──► [19.0 | ●]──► [21.5 | NULL]
            prev          cur

after    [18.2 | ●]───────────────► [21.5 | NULL]        then free(cur)
```

Order again: `prev->next = cur->next` must read `cur->next` *before* `free(cur)`.

The awkward case is the **first** node: it has no `prev`, and `head` has to change instead. Three ways to deal with it:

1. **Special-case it**: `if (prev == NULL) list->head = ...; else prev->next = ...;`. Longest, easiest to read. Fine for the lab.
2. **Dummy head node**: a fake node before the first one, so every real node has a `prev`.
3. **Pointer to the link**: walk with a `Reading **` that points at "the pointer I might have to change". That's `&head` at first, then `&node->next`.

The third one looks odd at first. Here it is for a *sorted insert*:

```c
Reading **link = head;                           // head is a Reading ** parameter
while (*link != NULL && (*link)->temp < t)
	link = &(*link)->next;

n->next = *link;
*link = n;
```

Ran inserting 19.0, 21.5, 17.0, 20.1:

```
19.0
19.0 21.5
17.0 19.0 21.5            ← new first node, no special case
17.0 19.0 20.1 21.5       ← middle, same two lines
```

Deletion can use the same walk. Draw it before you code it (Lab 1).

**Cases to draw and test for remove:** empty list, only node, first node, middle node, last node, value not present, value present twice (only the first goes).

## 5. Freeing a list: save `next` first

The obvious loop is wrong:

```c
for (Reading *p = head; p != NULL; p = p->next)
	free(p);
```

`p = p->next` runs *after* `free(p)`, so it reads freed memory. Ran:

```
GCC:    warning: pointer 'p' used after 'free' [-Wuse-after-free]
plain:  free(): invalid pointer        Aborted, exit 134
ASan:   heap-use-after-free ... READ of size 8 ... 8 bytes inside of 16-byte region
```

"8 bytes inside" a 16-byte node is the `next` field. Save it before you free:

```c
while (head != NULL) {
	Reading *next = head->next;
	free(head);
	head = next;
}
```

**Ownership:** the list owns its nodes, and the caller owns the `List`. So `list_destroy` frees every node, *then* the struct. The other way round, you'd be reading `list->head` out of freed memory.

## 6. ASan can miss list leaks

**Don't trust a silent ASan run in this module.** This builds 100 nodes and frees only the struct that holds `head`:

```c
for (int i = 0; i < 100; i++)
	l->head = mk(i, l->head);
free(l);                      // none of the 100 nodes
```

All 100 leaked. Ran three ways:

```
./leak3                                    16 byte(s) leaked in 1 allocation(s)       ← missed 99
LSAN_OPTIONS=use_stacks=0 ./leak3          1600 byte(s) leaked in 100 allocation(s)   ← correct
```

A 3-node list where only the first node was freed was worse: **no report at all**, exit 0. With `use_stacks=0` it reported the 2 missing nodes.

**Why:** the leak checker calls a block "leaked" only if it can't find any pointer to it. It scans the stack too, and old values from finished function calls can still be sitting there. One stale pointer to one node makes that node look alive, and through `next`, every node after it. (That the stack is the cause is confirmed by the `use_stacks=0` runs. I didn't track down the exact stale slot.)

So for the "no leaks" exit criterion:

1. Run with `LSAN_OPTIONS=use_stacks=0`. It also reports memory held only by a local if you call `exit()` deep inside a function (ran: the default run was silent, this one reported it). That memory was never freed either, so decide case by case.
2. Use Valgrind once it's installed, and compare `allocs` with `frees` in its `HEAP SUMMARY`.
3. Or count nodes yourself while developing: `live++` after each node `malloc`, `live--` at each `free`, and print it at the end. Ran on 100 nodes with only the head freed: `live=99`.

## 7. The tail pointer

Without `tail`, append has to walk the whole list each time. Building a list by appending (ran, `-O2`):

| Items | Time |
|---|---|
| 10,000 | 102 ms |
| 20,000 | 405 ms |
| 40,000 | 1628 ms |

Double the items, four times the time: that's O(n²) in total. A `tail` pointer makes each append O(1).

The cost is a second pointer to keep correct. The classic bug is removing the last node and forgetting `tail`:

```
before    head ──► [18.2 | NULL] ◄── tail
bad       head = NULL            tail ──► (freed node)
right     head = NULL            tail = NULL
```

Ran the bad version, then appended 19.0:

```
plain:  head is NULL                            ← no crash; the new reading just vanished
ASan:   heap-use-after-free ... WRITE of size 8 (in add)
```

**Two rules to check after every operation:** `head == NULL` exactly when `tail == NULL`, and when there is a tail, `tail->next == NULL`.

Note that `tail` makes *append* fast, not *remove last*. That still needs the node before the tail, so you still have to walk.

## 8. Stack: last in, first out

A stack is a list where you only touch one end.

| | List backend | Array backend |
|---|---|---|
| top is | `head` | `data[size - 1]` |
| push | prepend, O(1) | append, amortized O(1) (your Project 9) |
| pop | remove first, O(1) | `size--`, O(1) |

Lab 3 asks for the list backend. Make `head` the top: at the tail end, every pop would need a walk.

**Pop returns two things**: whether it worked, and the value. Same shape as `parse_positive_int` (2.4 notes §6): status as the return value, result through `int *out`, and `*out` written only on success. Copy the value out *before* freeing the node.

## 9. Queue: first in, first out

**Linked version:** enqueue at `tail`, dequeue at `head`. It has to be that way round, because removing at the tail needs a walk (§7). Dequeuing the only node is the `tail` bug from §7.

**Ring buffer version:** a fixed array whose indexes wrap around. Keep `head` (the oldest item) and `count`; the next free slot is `(head + count) % cap`. Ran with a capacity of 4 (`.` = empty):

```
put A    head=0 count=1 next write=1  [A...]
put B    head=0 count=2 next write=2  [AB..]
put C    head=0 count=3 next write=3  [ABC.]
get      head=1 count=2 next write=3  [.BC.]
get      head=2 count=1 next write=3  [..C.]
put D    head=2 count=2 next write=0  [..CD]
put E    head=2 count=3 next write=1  [E.CD]     ← wrapped
put F    head=2 count=4 next write=2  [EFCD]     ← full
put G -> -1
drain: CDEF                                      ← still in arrival order
```

Three traps:

- **Full and empty look the same** if you only store `head` and `tail` indexes: both mean `head == tail`. Above, `next write == head` when full (2 and 2) and also at the start (0 and 0). Storing `count` avoids it.
- **Growing with a plain `realloc` breaks the order** once the data has wrapped. Ran on `[EFCD]` with `head=2`, growing 4 to 8: reading in order gave `CD??` instead of `CDEF`. The wrapped part has to move, so allocate a new block and copy the items out in queue order, starting at index 0.
- **Stepping backwards with `size_t`**: `(i - 1) % cap` at `i = 0` wraps to a huge number first (2.2 notes §9). Ran: `% 5` gave 0 instead of 4. `% 4` gave 3, which is right, but only because 4 is a power of two. Write `(i + cap - 1) % cap`.

## 10. List or array?

| Operation | Linked list | Dynamic array |
|---|---|---|
| get item *i* | O(n) | **O(1)** |
| insert/remove at front | **O(1)** | O(n), everything shifts |
| append | O(1) with `tail` | amortized O(1) |
| insert/remove at a spot you already hold a pointer to | **O(1)** | O(n) |
| memory for `int`s | 16 bytes per node, plus `malloc` overhead | 4 bytes per item, plus spare capacity |
| item addresses | **never move** | can move on `realloc` |

Big-O hides one more thing. Summing 5 million `int`s is O(n) either way (ran, `-O2`):

```
array                                   2.5 ms
list, nodes in the order allocated     10.3 ms
list, nodes in shuffled order           732 ms
```

Array items sit next to each other, so the CPU cache loads many at once. List nodes can be anywhere, and each `next` may have to wait for main memory. (The timings are measured. The cache explanation is standard, and Part 6 goes into it. Your numbers will differ.)

**A list wins when** you insert or remove a lot at the front, or at places you already hold a pointer to, or when other code keeps pointers to items that must not move. **Otherwise, start with an array.**

---

## Check yourself

- Draw prepend on an empty list. Does it need a special case? What about append with a `tail`?
- Why does `list_prepend(List *list, ...)` work when `push_bad(Reading *head, ...)` doesn't?
- You free a 3-node list and ASan prints nothing. What have you proved?
- Why must a linked queue dequeue at `head` and not at `tail`?
- In a ring with `cap = 4`, `head = 3`, `count = 2`: which indexes hold data, and where does the next item go?
