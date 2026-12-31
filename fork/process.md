<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Process: From an Idea to `trunk`

Agents work in parallel and share the owner's GitHub account. Put your session
identifier in the description of a pull request and in every comment that you
write yourself.

## Steps

1.  **Choose.** Take the next open item from [STATUS.md](/fork/STATUS.md) or a
    known failure, after a look at the open pull requests (rulebook R8). Prefer
    work whose result a design page or upstream's code already decides.
2.  **Prove the cause.** Reproduce the defect with a small program, find the
    line that causes it, and check what else the same cause breaks. Then look in
    [causes.toml](/fork/causes.toml), the causes that several known failures
    share. If yours is there, fix the causes that it `needs` first, and then the
    cause and not one of its programs. If yours is missing and explains three or
    more failures, add it in a pull request of its own before the fix. A
    prototype is welcome at any time.
3.  **Design Gate, when the design changes.** That is a change, of code or of a
    page under `docs/design/`, that sets behaviour which upstream and our design
    pages on `trunk` do not settle, that changes a data model or an interface
    which several parts of the compiler share, or that needs more than one pull
    request. Open a draft with a `## Design brief` in the description: the
    invariant, the cause, the evidence, the data model, the options that you
    rejected, the split. A fix that follows settled design, a test, a move, a
    comment or a correction of a document needs no gate. The gate approves the
    approach and not the text: ask again only when the approach changes.
4.  **Write it and test it.** `fork/devkit/kit.py` runs the golden tests and the
    conformance suite. Then test the property and not your examples, before the
    first review. Say in one sentence what is true afterwards, list the axes
    along which the input can vary (from the enums, the callers and Clang's own
    rules, not from memory), and generate a program for each combination, with
    the result that the design gives. Run them with the compiler of `trunk` too:
    **nothing that `trunk` gets right becomes an error, a crash or another
    value, and nothing that it rejects becomes a silent wrong value.** Include
    other value representations, generics and templates with two specifics, two
    files, C++ on both sides and `--optimize=speed`, and code with an error,
    such as a misspelled name, in each part that the change looks at. The
    description names the axes. The generated programs stay out of the pull
    request, except those that show a boundary or a defect.
5.  **Open it for review.** The description says why the change exists and what
    is true afterwards. Mark a draft ready after its push has reached GitHub: a
    draft runs no jobs. A pull request with code gets lint and `clangd-tidy`,
    and the full suite runs once, for the batch it lands in. GitHub stopped
    Actions here on 2026-12-31 because of 195 hours of runs in one day. So
    collect the findings of a review and the merge of `trunk` in one push, have
    one run at a time, and never start one to learn what the compiler does.
6.  **Code Review.** Start it when the lint and `clangd-tidy` jobs are green.
    [AGENTS.md](/AGENTS.md) has the message for the reviewer. A pull request
    that changes only documents, comments or records needs none, with four
    exceptions that decide what others get away with: the rules (this page, the
    rulebook, `AGENTS.md`), the review skills (`upstream_maintainer_review`,
    `review_testdata_changes`), a design page that sets behaviour, and a bullet
    of the gap analysis that becomes `DONE`. A batch (step 7) needs none either.
7.  **Land it in a batch.** `Gate Result`, which the ruleset of `trunk`
    requires, exists only for a branch `dev/batch-*`, and for a pull request
    that changes nothing but documents, which merges by itself if no batch is
    open. Ready for a batch is a pull request whose lint and `clangd-tidy` jobs
    are green on its head and whose review allows it: the batch doesn't check
    the size, the age or the trailers of each one. Merge every ready one with
    `git merge --no-ff` into a branch `dev/batch-<name>` from `trunk`, also if
    there is only one. Run the golden tests and the conformance suite on it, and
    open a pull request that lists the review records. When its `Gate Result` is
    green, merge it with a merge commit, without asking anyone. It needs no
    review of its own, because `check_pr_policy.py` refuses a batch that holds
    anything but merges without a conflict. One batch is open at a time, because
    each landing makes the others start again. So look first for an open pull
    request from a branch `dev/batch-*`, and write a comment there: it takes
    yours in when it has to start again anyway, and otherwise yours is in the
    next one. A batch whose run failed holds nobody: find the pull request that
    causes it, say so there, close the batch, and make a new one with another
    name and without that pull request. When two of them conflict, or change
    each other's golden output, merge one into the other, settle it there by the
    rules below, and make the batch from that. If both together are above the
    size cap, land one of them first instead, and merge `trunk` into the other.

## What a review allows

-   **`PASS`:** merge. Its `FIX` findings are done first (tests, comments, text,
    records); one reply says how. Its `MINOR` findings are optional. A defect
    that it names under "Open" gets a known-failure program, there or in the
    next pull request. A repair that leaves a case as it was can land: the
    description says so, and a known-failure program records it before the
    merge. If the author repairs the case after all, that change gets a review
    of its own, also if a record tried it.
-   **`REVISE`:** the behaviour is wrong, or a test that is needed to know it is
    missing or wrong. Fix the cause in new commits and get a new review. After a
    second `REVISE`, cut the change down to the part that holds and land that,
    or close it and start again. Do not patch a third time.
-   **`SPLIT_INTO_PREREQUISITES` and `REDESIGN_FROM_SCRATCH`:** the diff does
    not merge. Land the prerequisites first, or change the approach.
-   The latest record counts, and a new one needs a change. A `PASS` still holds
    after its `FIX` findings, after formatting, after a change that needs no
    review by step 6, and after a merge of `trunk` or of another reviewed pull
    request with the golden output that `kit.py update` wrote after this merge.
    Everything else gets a review of that change alone, so also golden output
    that the author regenerated for another reason, an expected result, a
    `CHECK` line that was edited by hand, and a merge with a conflict in code
    (`git show --remerge-diff`).
-   Post every record as it came. An agent never writes a `PASS` for its own
    work.

## The owner

The owner sets the direction and is not a step of this process. Decide what the
design, upstream or the code can answer, record it, and go on. Ask only for what
nobody else can give: money, credentials, settings of the repository or of an
account, anything published outside this repository, or giving up a goal of
Carbon 0.1. Report in the chat in plain words what works now, what does not, and
what comes next.

## Upstream sync

Merge upstream's `trunk` about every two weeks, on a branch
`dev/upstream-sync-<commit>`, in steps of at most about 50 commits. A conflict
takes upstream's side unless a fork feature needs otherwise; the message of the
merge commit then gives the reason for the path. The review covers how conflicts
were resolved and the branch's own commits, not upstream's content. A sync goes
before other work: land it within days. After the merge, disable every workflow
that it added, and bring `fork/upstream_tests.txt` up to date with `python3 -B
fork/ci/check_upstream_tests.py --write -- python3 -B fork/devkit/kit.py
update`. A code change that alters how the compiler does on upstream's own tests
does the same, and gives a reason for each new error.

## Records

These files are for the next agent, so they hold what cannot be computed:
[STATUS.md](/fork/STATUS.md) the next actions,
[decision-log.md](/fork/decision-log.md) the choices that upstream has not made,
[gap-analysis.md](/fork/gap-analysis.md) the state of each 0.1 bullet,
[LESSONS.md](/fork/LESSONS.md) the traps. Change them in the pull request that
makes them wrong; no pull request follows to refresh them. The tracked
scoreboard (`fork/conformance/out/scoreboard.json`) is refreshed by each
upstream sync and by a pull request that withdraws, renames or removes a passing
program, from a run of `Fork CI` by hand on its branch, with the mode `gate`.
