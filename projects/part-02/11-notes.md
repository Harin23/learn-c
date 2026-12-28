# Notes — Project 11: Callback-Based Menu

Background for [Project 11](11-callback-menu.md). Function pointers, dispatch tables and error codes are in the [Module 2.4 notes](../../labs/part-02/m2.4-function-pointers/notes.md). This page covers how the menu pieces fit together. The menu is yours to write.

Runs below used GCC 15.2 on 2026-12-27. Points without a run are marked as reasoning.

## Rubric → where it's covered

| Rubric line | Notes |
|---|---|
| Dispatch via function pointer table | 2.4 §3 (dispatch table, designated initializers) |
| Error codes in the loop | 2.4 §6, §7 (report, don't `exit()`) |
| Invalid input handled | your Project 5 `prompt_int` (`fgets` + `strtol`) |
| Multi-file + header guards | Part 1 Project 7 [notes](../part-01/07-notes.md) |
| Valgrind-clean | 2.5 §2. The menu has no `malloc` unless you add one, so it should be clean from the start |

## How the pieces fit

```
main.c     builds: static const MenuEntry entries[] = { {"Greet", action_greet}, ... };
           calls:  run_menu(entries, sizeof entries / sizeof entries[0]);
menu.c     run_menu: print labels 1..count, read a number, call entries[choice - 1].action()
actions.c  the actions; each returns a MenuResult
```

- **The table is data, the loop is generic.** `run_menu` never mentions "greet" or "counter". Adding an action means adding one line to the table. That's the point of the project.
- **`sizeof entries / sizeof entries[0]`** works in `main`, where `entries` is a real array. Inside `run_menu` it's a pointer, which is why `count` is passed in (2.1 notes §4).
- **Menu numbers start at 1, the array at 0**: `entries[choice - 1]`, after checking `1 <= choice <= count`. That's exactly where an off-by-one hides (1.5 notes). Test choosing `0` and `count + 1`.
- **`MenuAction` is `MenuResult (*)(void)`**: actions take no arguments, so anything they need comes from input or from their own `static` state.

## The loop's decisions

| Action returns | `run_menu` should |
|---|---|
| `MENU_OK` | redisplay the menu |
| `MENU_ERR_INVALID` / `MENU_ERR_IO` | print an error **naming the code** (a `switch` `to_string`, as in Lab 3), then keep going |
| `MENU_QUIT` | return, and `main` returns 0 (test 4: "exits 0") |

The spec says the loop ends when "user selects quit entry, **or** an action returns `MENU_QUIT`". If your quit entry is itself an action that returns `MENU_QUIT`, those are the same path, and the loop needs no special case for quit.

**End of input:** when `fgets` hits EOF (Ctrl-D, or the end of a `< tests.txt` file), the loop must end, not spin. The Part 1 gradebook starter hung exactly this way (Project 7 notes §1b). Return `MENU_QUIT` or `MENU_ERR_IO` from the input routine and stop. Decide what exit code that means.

## The counter action: `static` local

```c
MenuResult action_counter(void)
{
	static int count = 0;      // one variable for the whole program, starts at 0, survives between calls
	count++;
	printf("Counter: %d\n", count);
	return MENU_OK;
}
```

(This snippet is reasoning, not run. 2.3 notes §1 showed with `nm` that a `static` local lives in .bss for the program's whole lifetime.) Test 2 ("select counter twice — count increments") checks exactly this.

## The greet action

It reads a name with `fgets`. The Part 1 trap applies: if the menu choice was read with `scanf`, the leftover `'\n'` makes the name empty (Project 7 notes §1a, ran). Read every input with `fgets`. Strip the newline with `strcspn`. An empty name is a good case for returning `MENU_ERR_INVALID`.

## Extension: dynamic registration

"Add `MenuEntry` registration dynamically with your dynamic array from Project 9" means a growable array of `MenuEntry` instead of `int`. Your `IntArray` only stores `int`s, so you'd write a `MenuEntry` version of the same code (this repetition is what Part 3's generic structures solve). The labels are string literals, so there's nothing to free per entry. Free just the array.
