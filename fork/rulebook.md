<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Fork Rulebook

Hard size cap: keep this file under 120 lines. A rule stays only while it
prevents defects. An audit of 167 review records and 183 failed CI runs
(2026-12-22) removed those that only made work wait: approvals by the owner,
file locks, a cap on open pull requests, reviews of prose, counts kept by hand.
Before you add a rule, name the defect that got through without it. Older rules
(`R11` to `R33`) and `fork/<lane>/plan.md` citations resolve at
`git show cb7821735:<path>`.

## The 10 Rules

-   **R1. Upstream first, data model first.** No drift from upstream Carbon.
    Nothing is out of scope that Carbon 0.1 needs. Refactor the shared
    abstraction instead of adding parallel state beside it, and adopt upstream's
    version whenever work overlaps. When upstream has not settled a question,
    keep the mechanism apart from the policy, choose a default, record it in
    [decision-log.md](/fork/decision-log.md) and go on. Fix the cause: a change
    that only makes one program pass is not finished.
-   **R2. Green `Fork CI` before every merge.** `Gate Result`
    (`.github/workflows/fork_ci.yaml`) covers lint, all Bazel tests, the
    conformance suite and `clangd-tidy`, on a batch that is up to date with
    `trunk` ([process.md](/fork/process.md), step 7); the ruleset
    ([trunk_ruleset.json](/fork/ci/trunk_ruleset.json)) enforces it. A test is
    never skipped, weakened or run again until it passes: a red check has a
    cause, find it.
-   **R3. Tests state what is right.** Whoever confirms a defect adds a program
    with the right result, marked `// KNOWN-FAIL:` until the defect is fixed
    ([conformance/README.md](/fork/conformance/README.md)), and sets its bullet
    in [gap-analysis.md](/fork/gap-analysis.md) to `PARTIAL`. The fix removes
    the mark. `fork/ci/check_oracle_integrity.py` refuses a change that deletes
    or weakens a test, an expected result or a protected harness file; a
    legitimate one names the exact path in an `ALLOW-ORACLE-CHANGE:` trailer.
    Golden `CHECK` lines come from `kit.py update`, never from an editor. A
    bullet is `DONE` only with no known failure, at least 3 programs that do
    real work, a comparison with C++ or an interop test in both directions,
    tests of its errors, the same results with `--optimize=speed`, and a run on
    each system that it claims.
-   **R4. Small pull requests that land.** At most 400 added source lines and
    1,200 added test lines, and at most 168 hours from opening to merge:
    `Fork CI` fails above that (`fork/ci/check_pr_policy.py`). Split a bigger
    change; a problem found on the way is a pull request of its own. An upstream
    sync (branch `dev/upstream-sync-<commit>`) and a batch of reviewed pull
    requests (`dev/batch-<name>`) have no size cap. Finish what is
    open before you start something new. A golden test or a conformance program
    is the normal test; write a C++ `*_test.cpp` for an invariant that these
    cannot show.
-   **R5. Compiler source free of fork paperwork.** No `D-xxx`, `W-nnn`, `F-nnn`
    or plan citations in comments under `toolchain/` or `core/`. Comments say
    what the code is, as upstream's do.
-   **R6. A reviewer with an empty context.** Every pull request that changes
    code, tests or these rules gets a Code Review before it merges, and one that
    changes a design gets a Design Gate first ([process.md](/fork/process.md)
    says which). A batch has none: it merges what was reviewed.
    An agent that wrote, planned or discussed the change never reviews it. The
    reviewer runs its own test on the head. Its record is posted as it came.
-   **R7. Clean git.** A branch `dev/<topic>` from `trunk`, a pull request
    against `trunk`, merge commits only. Never push to `trunk` or to another
    agent's branch, and never squash, rebase, amend or force-push what was
    pushed.
-   **R8. Look before you start.** Read the list of open pull requests and what
    they change. When two overlap, the one that lands second merges the other;
    nobody waits for a lock. Do not start work that another agent is doing.
-   **R9. Compile in the session.** `fork/devkit/kit.py` builds and tests the
    toolchain ([AGENTS.md](/AGENTS.md), "Local Compiler"). Never use the owner's
    machine, never install Bazel, and never start a `Fork CI` run to learn what
    the compiler does. Upstream's workflow files stay as they are; one that a
    sync adds is disabled and listed in `fork/ci/tracked_workflows.txt`.
-   **R10. Report what you measured.** Never claim a result that you did not
    observe. End a description or a report with what was measured, what was not,
    and what is open. Do not write down a number that a command can print:
    name the command. No AI model names in code, docs, descriptions or commit
    messages, except in the trailers that tools add.
