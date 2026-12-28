# Part 11 Labs

Worksheets, checklists, and practice materials for upstream contribution workflow. This part produces real patches — doc/comment fixes recommended for Project 52 Part B.

## Setup

```bash
export KERNEL_SRC="$HOME/src/linux"
./scripts/verify-part-11.sh
```

Optional (Path A — actual send):

```bash
pip install --user b4   # or: sudo apt install b4
# configure git send-email — see resources/part-11.md
```

## Submission Paths

| Path | When to use |
|------|-------------|
| **A** | Send patch to mailing list or open Mesa GitLab MR (mentor approval encouraged) |
| **B** | Full artifact package locally (series + cover letter + CONTRIBUTION_REPORT.md); explicitly not sent — valid for curriculum completion |

## Worksheets

| Worksheet | Module |
|-----------|--------|
| [m11.1-patch-review/11.1-patch-review-practice.md](m11.1-patch-review/11.1-patch-review-practice.md) | 11.1 |
| [m11.2-contribution-process/11.2-upstream-submission-plan.md](m11.2-contribution-process/11.2-upstream-submission-plan.md) | 11.2 |
| [m11.3-upstream-workflow/11.3-contribution-execution.md](m11.3-upstream-workflow/11.3-contribution-execution.md) | 11.3 |

## Checklists

| Checklist | Use when |
|-----------|----------|
| [upstream-submission-checklist.md](checklists/upstream-submission-checklist.md) | Before sending or exporting Project 52 Part B |
| [curriculum-completion-checklist.md](checklists/curriculum-completion-checklist.md) | Final curriculum sign-off |

## Practice Materials

| Material | Module |
|----------|--------|
| [m11.1-patch-review/sample-patches/](m11.1-patch-review/sample-patches/) | 11.1 — review lab patches with intentional flaws |
| [m11.1-patch-review/lab3-rebase-practice/](m11.1-patch-review/lab3-rebase-practice/) | 11.1 — interactive rebase exercise |
