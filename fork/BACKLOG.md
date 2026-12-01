<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Fork Backlog

Hard caps: at most 15 entries and 80 lines. This file holds real problems that a
review or CI found and that were deliberately not fixed on the spot. It is not a
work queue. Work comes from the prioritized actions in
[fork/STATUS.md](/fork/STATUS.md); nothing here outranks a milestone item.

## Rules

-   **Entry bar.** An entry names a defect or a gap, points at its evidence (a
    PR comment, a CI run, a commit), and says what it puts at risk: the gate's
    integrity, a milestone item, or the cost of the next upstream sync. Style
    nits, renames, comment wording, and nice-to-have ideas do not qualify. Fix
    those in the PR that found them, or drop them.
-   **No backlog-only work while a milestone item is open.** An entry is fixed
    in one of two ways: inside a PR that already touches the same files, or in
    the single sweep PR allowed every two weeks, which closes at most five
    entries.
-   **Full means full.** Adding a sixteenth entry requires closing, merging, or
    deleting another one in the same PR, named in the PR text.
-   **Entries expire.** Each carries the date it was added. Six weeks later it
    is either promoted into `fork/STATUS.md` because it blocks real work, or
    deleted, with one line in the PR that removes it saying which.
-   **Closing entries is not progress.** Owner digests report milestone items
    moved, never entries closed.
-   **Shape.** One table row per entry. Size is `S` (under an hour, inside
    another PR) or `M` (a PR of its own).

## Entries

| Added | Area | Problem | Risk | Evidence | Size |
| --- | --- | --- | --- | --- | --- |
| 2026-12-01 | Gate | Nothing checks that a new test would fail if the change it covers were reverted. The guard's own split-downgrade self-test passed while the check it covered never fired on real files. | Gate integrity: tests that pass without testing | PR 72 round-1 review, third blocker | M |
| 2026-12-01 | Gate | No CI job hunts compiler crashes by combining new upstream features with fork features. The upstream sync had three merge-introduced defects, two of them crashes, under a fully green test suite; reviewers found them by hand. | Milestone: a crash in a supported feature | PR 73 description, review-fix commits `6e26f9a38` and `8219d142a` | M |
| 2026-12-01 | Gate | No PR reports how much the fork changes upstream-owned files. Scope is widening, and that number is what the next upstream sync costs. | Upstream sync cost | PR 73 (2467 changed paths for 197 upstream commits) | M |
| 2026-12-01 | Gate | The guard misses three shapes: a passing split gutted with a `fail_todo_` twin added; a program with no baseline row vanishing from the scoreboard; paths that git quotes, which skip every check. | Gate integrity | PR 72 round-2 review, deferred list | M |
| 2026-12-01 | Gate | Files the gate job runs or depends on from the PR checkout are neither protected nor printed: `.github/actions/**`, `scripts/run_bazel.py`, build-script targets, `min_prelude`. | Gate integrity | PR 72 round-2 review, deferred list | M |
| 2026-12-01 | Gate | A top-level directory token such as `toolchain/` excuses everything under it, the protected harness files included, and the guard's last line gives no count of excused items. | Gate integrity | PR 72 round-2 review, deferred list | S |
