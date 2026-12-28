# Lab 1.5.3 — Git Workflow

Use Git the way the capstone needs: a repository, small commits, a feature branch, a merge, and a conflict you resolve yourself.

From [Module 1.5](../../../../part-01-programming-foundations/module-01-05-debugging-git/README.md#lab-3-git-workflow):

> 1. Initialize a Git repo for your capstone project
> 2. Create a branch `feature/csv-load`
> 3. Implement CSV loading on that branch
> 4. Merge back to `main` (or `master`)
> 5. Resolve a deliberate merge conflict if practicing with a partner

Background: [notes.md](notes.md). This lab is done **inside your capstone repo** (Project 7), so the history you build here counts toward the capstone's "at least 5 meaningful commits".

## What this lab teaches

- The three places a change lives: working tree → staging area (index) → commit
- Reading your own diff before committing
- Branches as cheap, separate lines of work, and what a merge does
- Resolving a conflict by hand
- Writing commit messages in the imperative mood that say *why*

## Requirements

Items 1–5 come from the module brief. Items 6–9 were added to practice this module's concepts; they are not in the module README.

### Core (from the module brief)

1. `git init -b main` in the capstone folder (like your other projects under `project-repos/`).
2. `git switch -c feature/csv-load`.
3. Implement `io_load_csv` on that branch, in **at least two** commits.
4. Switch back to `main` and merge the branch.
5. Create and resolve a merge conflict. No partner needed: notes section 6 shows how to cause one solo.

### Practice (added for this lab)

6. Add a `.gitignore` in the **first** commit, before any build, so `gradebook`, `*.o` and `gradebook.csv` are never committed.
7. Run `git diff` (unstaged) and `git diff --staged` before every commit, and read them.
8. Every commit message: an imperative subject of 50 characters or fewer ("Add CSV load", not "added csv stuff"), plus a body line saying *why* when it isn't obvious.
9. After the merges, save the output of `git log --oneline --graph --all` into your capstone README.

## Done when

- [ ] `git status` is clean, and `git ls-files` shows no binaries, `.o` files or `gradebook.csv`
- [ ] `feature/csv-load` exists (or existed) and its commits are in `main`
- [ ] The graph shows at least one merge, and at least one conflict was resolved by hand (no `<<<<<<<` markers left; `grep -rn '<<<<<<<' .` prints nothing)
- [ ] The code still builds with no warnings after every merge
- [ ] You can explain: `git add` vs `git commit`; what `HEAD` is; fast-forward vs merge commit; what the conflict markers mean
