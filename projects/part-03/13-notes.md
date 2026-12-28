# Notes — Project 13: Singly Linked List Toolkit

Background for [Project 13](13-linked-list-toolkit.md), which is Lab 2 of the module finished properly. The core ideas are in the [Module 3.1 notes](../../labs/part-03/m3.1-lists-stacks-queues/notes.md). `list.c` is yours to write.

Runs below used GCC 15.2 on 2026-12-27. Reasoning-only points are marked.

## Rubric → where it's covered

| Rubric line | Notes |
|---|---|
| Prepend/append correct | 3.1 §2 (order), §3 (why `List *` works), §7 (`tail`) |
| Remove and contains correct | 3.1 §4 (three ways to handle the first node) |
| `destroy` frees all memory | 3.1 §5 (save `next`, nodes before struct) |
| `list_print` readable format | below |
| Valgrind-clean | 3.1 §6. **A silent ASan run isn't enough for lists** |
| Zero warnings | the starter builds with none (ran) |

## Starting point

The starter compiles, but every function is a stub. Ran `./list_demo` as shipped:

```
[]
length=0 contains 3=0
[]
```

The target, from the calls in `main.c` (ran with a throwaway array version behind the same `list.h`):

```
[1 -> 3 -> 5]
length=3 contains 3=1
[1 -> 5]
```

Replace `int placeholder;` in `struct List` with your real fields, and set each of them in `list_create`. `malloc` doesn't zero anything (2.2 notes §3), so a `head` you don't set is garbage, not `NULL`.

## Design points

**Two different return conventions.** `list_prepend`, `list_append` and `list_remove` return 0 for success and -1 for failure. `list_contains` is a yes/no question: 1 for yes, 0 for no. So `if (list_remove(list, 3))` is true when it *failed*. Write `== 0`, and put the meaning in the header comments.

**If `malloc` fails, change nothing.** Allocate and check the node first, then touch the list. A -1 then means the list is exactly as it was (the same rule as Project 9).

**`list_length`: walk or store?** Walking is O(n) and can't be wrong. A stored `length` is O(1), but every insert and remove has to update it. Either passes the rubric. If you store it, test it after a failed remove, which must not change it. (Reasoning.)

**`list_print` separators.** The arrow goes *between* items: 3 items, 2 arrows. Print `" -> "` before every item except the first. The empty list then needs no special case and prints `[]`.

**`list_destroy(NULL)`**: `free(NULL)` is a no-op, so callers may expect the same here. Without a check, reading `list->head` crashes. Decide, and document it.

**`const List *`** on `contains`, `length` and `print` protects the struct's own fields, not the nodes. `list->head->value = 9` still compiles through a `const List *`, because only the `head` pointer itself is const. (Ran: that line compiled with no warning, while `list->head = 0` was an error.) Walk with a `const` node pointer to protect the nodes as well.

## Testing

`main.c` only removes from the middle. Add these, and print the list after each:

| Case | Expect |
|---|---|
| remove from an empty list | -1, `[]` |
| remove the only item | 0, `[]`, and **then append**, which catches a stale `tail` |
| remove the first of three | 0, `head` moved |
| remove the last of three | 0, **then append** again |
| remove a value that isn't there | -1, unchanged |
| `[2 -> 7 -> 2]`, remove 2 | `[7 -> 2]`, only the first match |
| destroy an empty list, and a 1000-item list | no leaks |

Leak check until Valgrind is installed (3.1 §6):

```bash
gcc -std=c11 -Wall -Wextra -g -fsanitize=address,undefined -o list_asan list.c main.c
LSAN_OPTIONS=use_stacks=0 ./list_asan
```

## Extension: `list_reverse`

In place means no new nodes: each `next` gets turned around. You need three pointers (previous, current, next), because once you overwrite `cur->next` you've lost the way forward. It's the same "save `next` first" as §5. Draw three nodes and step through it on paper. If you keep a `tail`, it changes too.
