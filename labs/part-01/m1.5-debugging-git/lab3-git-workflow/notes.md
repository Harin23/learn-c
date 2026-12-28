# Notes — Git Fundamentals

Background for [this lab](README.md). Every command and output below was run with git 2.53 in a throwaway repository on 2026-12-27. Commit hashes will differ for you.

You've been using Git already (your project repos have real histories). These notes fill in the *model* behind the commands, plus branching, merging and conflicts, which your history hasn't needed yet.

---

## 1. Three places a change lives

```
 working tree  ──git add──►  staging area (index)  ──git commit──►  repository (history)
 (your files)                (the next commit)                      (saved snapshots)
```

- **Working tree**: the files you edit.
- **Staging area / index**: what will go into the *next* commit. `git add` copies a file's current content here.
- **Commit**: a saved snapshot of the whole staged tree, plus author, date, message and a pointer to its parent commit(s).

`git status --short` shows which place a file is in (ran):

```
?? main.c          ← untracked: Git has never seen it
A  main.c          ← after `git add`: staged, will be in the next commit
```

In general, the left column is the staged state and the right column the working tree. `M ` = staged change, ` M` = changed but not staged, `UU` = merge conflict (section 6).

**`git add` vs `git commit`** (oral checklist question 6): `add` chooses *what* goes into the next snapshot. `commit` *takes* the snapshot. The split lets you commit only part of what you changed, for example the bug fix but not the debug `printf`s.

## 2. Look before you commit

```bash
git diff            # working tree vs staging area: what you haven't added yet
git diff --staged   # staging area vs last commit: exactly what `commit` will save
```

Read `git diff --staged` before every commit. This is the module's "self-review habit": you'll catch leftover debug prints, commented-out code and files you didn't mean to add.

## 3. `.gitignore`

Lists patterns Git should pretend don't exist. Put it in the **first** commit, before you ever build:

```gitignore
# build output
*.o
gradebook

# runtime data
gradebook.csv
```

Your learn-c repo already ignores `gradebook.csv` and `*.o`, but the capstone is its **own** repository, so it needs its own `.gitignore`.

`.gitignore` only affects *untracked* files. If a binary is already committed, adding it to `.gitignore` won't remove it. You'd also need `git rm --cached <file>`. (Your `project-4` and `project-5` got this right: `git ls-files` lists only sources, the Makefile, the README and `.gitignore`, even though `main` and the `.o` files sit in the folder.)

## 4. Commit messages

```
Add CSV load for gradebook

Parse one student per line with strtol/strtod so a bad
score is rejected instead of silently becoming 0.
```

- **Subject**: imperative ("Add", "Fix", "Remove"), like an order to the codebase. About 50 characters, no full stop. Test it: "If applied, this commit will ___".
- **Blank line, then a body** when the *why* isn't obvious. The diff already shows *what* changed. The message is for the reason.
- **One logical change per commit.** "Add CSV load" and "fix menu typo" are two commits. That's also how you reach the capstone's 5+ meaningful commits honestly.

## 5. Branches and merging

A **branch** is just a movable name for a commit. `HEAD` is "the branch you're on now". Creating a branch is instant and copies nothing.

```bash
git switch -c feature/csv-load   # create + switch (older form: git checkout -b)
# ...edit, add, commit...
git switch main
git merge feature/csv-load
```

### Fast-forward

If `main` didn't move while you worked on the branch, Git just slides `main` forward. No new commit is created (ran):

```
Updating e96459a..067a5df
Fast-forward
 main.c | 1 +
* 067a5df Add CSV load stub
* e96459a Add empty main and .gitignore
```

The history is a straight line, and you can no longer see that a branch existed. To keep the branch visible, use `git merge --no-ff feature/csv-load`. It always creates a merge commit (ran):

```
*   401c8e9 Merge feature/b
|\
| * fa887ba b
|/
```

### Merge commit

If **both** branches have new commits, Git creates a merge commit with two parents (see the graph in the next section).

## 6. Causing and resolving a conflict, solo

A conflict happens when both branches changed **the same lines** differently. To cause one on purpose (ran):

```bash
git switch -c feature/a
# change `return 0` to `return 1` in main.c, then:
git commit -am "Return 1 from main"

git switch main
# change the same `return 0` to `return 2`, then:
git commit -am "Return 2 from main"

git merge feature/a
```

```
Auto-merging main.c
CONFLICT (content): Merge conflict in main.c
Automatic merge failed; fix conflicts and then commit the result.
```

`git status --short` shows `UU main.c`, and the file now contains both versions:

```c
<<<<<<< HEAD
int main(void) { return 2; }
=======
int main(void) { return 1; }
>>>>>>> feature/a
```

- Between `<<<<<<< HEAD` and `=======`: your current branch's version (`main`).
- Between `=======` and `>>>>>>> feature/a`: the incoming branch's version.

**To resolve:** edit the file into what it *should* be (one side, the other, or a mix), **delete all three marker lines**, build and test, then:

```bash
git add main.c
git commit            # Git pre-fills "Merge branch 'feature/a'"
```

Result (ran `git log --oneline --graph --all`):

```
*   384c132 Merge branch 'feature/a'
|\
| * d74a849 Return 1 from main
* | 05abe8e Return 2 from main
|/
* 067a5df Add CSV load stub
* e96459a Add empty main and .gitignore
```

Changed your mind mid-conflict? `git merge --abort` puts everything back to how it was before the merge.

A realistic conflict for the capstone: on `main`, change the menu text in `main.c` while `feature/csv-load` also edits `case 6:` in the same `switch`.

## 7. Commands you'll use daily

| Command | Purpose |
|---|---|
| `git status` / `git status --short` | where things stand |
| `git log --oneline --graph --all` | history as a picture |
| `git show <hash>` | one commit's message and diff |
| `git restore <file>` | throw away unstaged edits to a file (**destructive**) |
| `git restore --staged <file>` | un-stage, keeping the edits |
| `git branch` / `git branch -d <name>` | list branches / delete a merged one |

## 8. Pro Git

The module's reading is [Pro Git](https://git-scm.com/book/en/v2) chapters 1–3. Chapter 2 covers sections 1–4 above, and chapter 3 covers branching and merging (5–6).
