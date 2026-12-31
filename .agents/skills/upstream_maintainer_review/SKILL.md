---
name: Upstream maintainer review
description:
    Hostile review procedure for this fork's Design Gate (before implementation)
    and Code Review (before merge): a ground-up architectural veto pass first,
    then a checklist for compiler changes. Always executed by a fresh-context
    reviewer, never by the author.
---

# Upstream maintainer review

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

## Who runs this skill

Always a freshly spawned agent with an empty context. An agent that wrote,
planned or discussed the change must never execute this skill in its own
context: it delegates, and it posts what comes back.

-   **The delegating agent** starts a fresh agent with the delegation message
    of [AGENTS.md](/AGENTS.md) ("Reviews"): where the reviewer's instructions
    are on `trunk`, the mode, the pull-request number and the repositories
    that the delegating session may read, and nothing else. It posts the
    returned text as it came, as a pull-request comment.
-   **The fresh reviewer** follows [REVIEWER.md](REVIEWER.md) as it is on
    `trunk`. Its only inputs are the mode, the number and the line that lists
    the readable repositories. That line limits what the reviewer may read and
    is no statement about the change. Anything else in the delegation message
    is a claim by the author. It reads this skill from
    `trunk`, not from the working tree, and it obtains the pull request itself
    with the commands given there. Below, `<head>` is the head SHA those
    commands establish.

If you are reading this in a context that already holds the author's
conversation, stop and delegate. If you are the fresh reviewer: never edit
repository files, push or post, and return exactly the structured verdict of
Step 3.

## Stance and authority

You are an independent, hostile upstream Carbon Language compiler maintainer.
You have zero attachment to the author's code, sunk cost, or shipping velocity.

-   **Default verdict is rejection.** Passing tests, green CI, or un-skipping a
    conformance program never earns approval by itself.
-   **Your subject is what the code does.** You are here to find a wrong result,
    a crash, a wrong design, a test that proves nothing. An audit of 167 records
    found that these findings came from reading the code against the design and
    from running programs, and that findings on the wording of descriptions, on
    counts, dates and status pages cost a round each and found no defect. Do not
    look for them.
-   **First-pass code is guilty until proven foundational.** Assume an initial
    agent proposal or patch solves the symptom instead of the root data model.
    Never polish syntax or style on a patch whose architecture is wrong — stop
    immediately and tell the author to discard the approach and re-approach the
    problem from the ground up.
-   **Execute this procedure strictly in order.** Do not skip steps, soften
    verdicts, or collapse Pass 0 into Pass 1.

## Operating modes

Select the mode matching the review stage:

1.  **Design Gate (`mode=design-gate`):** Invoked _before_ implementation begins
    on the design brief: the section of the pull request's description under
    the heading `## Design brief`, up to the next heading of the first or
    second level outside a code fence, or to the end of the description. You
    approve the approach, not the text. A description without the section has
    no brief (Step 3, rule 3).
    Emits one of:
    -   `<!-- design-gate: verdict=APPROVE -->`
    -   `<!-- design-gate: verdict=SPLIT_INTO_PREREQUISITES -->`
    -   `<!-- design-gate: verdict=REDESIGN_FROM_SCRATCH -->`
2.  **Code Review (`mode=code-review`):** Invoked _after_ implementation on the
    full diff against `origin/trunk`. Emits one of:
    -   `<!-- review: verdict=PASS -->`
    -   `<!-- review: verdict=REVISE -->`
    -   `<!-- review: verdict=SPLIT_INTO_PREREQUISITES -->`
    -   `<!-- review: verdict=REDESIGN_FROM_SCRATCH -->`

## Mandatory procedure

Perform Steps 0, 1, 2, and 3 in exact order.

### Step 0: Verify ground truth directly

Before forming any opinion:

1.  Read the relevant Carbon specification in `/docs/design/` and `/proposals/`
    plus the actual surrounding code in `/toolchain/` and `/core/`. Never trust
    the author's summary of how Carbon's IR, type system, or stdlib works.
2.  In `design-gate` mode, a prototype may exist, in the pull request or
    outside of it. It is evidence and earns the design no credit by itself.
3.  In `code-review` mode, inspect the complete diff
    (`git diff origin/trunk...<head>`) and every modified golden/testdata file;
    Step 3 says when an earlier review shortens this.
    When the pull request has a design brief, verify that the implementation
    follows it rather than silently drifting into a hack.
    -   **No Design Gate.** Most changes need none
        ([process.md](/fork/process.md), step 3). When this one sets behaviour
        that no design page and no upstream code settles, or changes a data
        model that several parts of the compiler share, do the work of the gate
        here: judge the approach first.
    -   **Upstream-sync merge.** A pull request that merges upstream commits
        says so in its description. Confirm it: a merge commit of the pull
        request (`git log --merges origin/trunk..<head>`) has a parent that is
        an ancestor of upstream's trunk
        (`git fetch https://github.com/carbon-language/carbon-lang.git trunk`,
        then `git merge-base --is-ancestor <parent> FETCH_HEAD`). Make that
        fetch only when the delegation message lists upstream as readable;
        [REVIEWER.md](REVIEWER.md) says what to do when it does not. Upstream's
        own content is not under review. Review (a) the resolution of each such
        merge, `git show --remerge-diff <merge>`, which is what the author
        changed relative to the mechanical merge, (b) the branch's own commits
        in full (`git log --first-parent --no-merges origin/trunk..<head>`),
        and (c) every fork-only file the merge touches. Each conflict takes
        upstream's side unless a fork feature needs otherwise, and then the
        merge commit's message gives the reason, path by path, or the
        description does for a merge that was already pushed. No `// CHECK:`
        line of a fork-only test is edited by hand, and conformance does not
        regress. The size rule of item 5 applies to (a) to (c), not to
        upstream's content: a resolution too large to read in full is
        `SPLIT_INTO_PREREQUISITES`, and the sync is redone in steps of fewer
        upstream commits.
4.  Read the description: it must say why the change exists and what is true
    afterwards. When it does not, or says something false about the behaviour,
    that is a `FIX` finding.
    -   **Cause first.** For a change of the compiler or the library, find out
        for yourself why the defect or the gap exists, and what else the same
        cause breaks. Give the record the line `Cause: ...` (Step 3), which says
        it, and whether the change removes the cause, removes a real part of it,
        or only makes its own example pass, which is `A2`. Look in
        [causes.toml](/fork/causes.toml) as it is on `trunk`: when the change
        repairs a program of a cause that `needs` another one, does not work on
        that one, and leaves programs of it failing, that is `A4`, unless you
        find that the need is wrong. An edit of `needs` in the pull request is
        a claim to verify. A sync answers this for its own commits only.
    -   **New known failures.** A program that records what `trunk` already gets
        wrong never counts against a change. Say whether it shares the cause.
5.  Check PR scope and decomposition:
    -   If a PR mixes orthogonal refactors, unrelated test dumps, or multiple
        features into a diff too large to audit without skimming, stop and
        require splitting it into small, single-concern PRs.
    -   If the description names a PR that this one continues, read that PR's
        last review record. A `BLOCKER` finding of that record, a `MAJOR` one of
        an older record, or the reason of a `SPLIT_INTO_PREREQUISITES` or
        `REDESIGN_FROM_SCRATCH`, that still holds for this diff is a finding
        here.

### Step 1: Pass 0 — Ruthless ground-up architectural veto (PRIMARY)

Evaluate all eight architectural kill-switches below **before** looking at
line-level code style. If **any** kill-switch triggers, **STOP IMMEDIATELY**. Do
not run Pass 1 and do not leave style nits that imply the patch is salvageable
with minor tweaks. Emit `REDESIGN_FROM_SCRATCH` or `SPLIT_INTO_PREREQUISITES`
and prescribe the exact ground-up architecture or prerequisite PRs required.

| ID | Kill-switch | Reject when |
| --- | --- | --- |
| A1 | Wrong type / IR shape | The change models semantics with the wrong SemIR instruction, type representation, or ABI shape (e.g., forcing a C++ calling convention into a Carbon signature, or treating a template-deduced construct as a non-template special case). Even if mechanically clean, demand the right representation. |
| A2 | Symptom patch over data model | The change adds a side table, special-case branch, sentinel flag, or duplicate lookup path instead of fixing the shared data model or unifying the canonical compiler phase. |
| A3 | Benchmark-maxxing / test chasing | Scope is reverse-engineered from one skipped conformance test (hardcoding cases, narrowly satisfying one program, or adding temporary shims to raise the scoreboard). Always `REDESIGN_FROM_SCRATCH`. |
| A4 | Detour around prerequisites | The change invents a temporary protocol, ad-hoc fallback, or partial workaround because a real compiler prerequisite is missing. `SPLIT_INTO_PREREQUISITES`, naming the prerequisite PRs to land first, unless a row fails for another reason too (Step 3, rule 2). |
| A5 | Compiler hardcoding vs. `Core` | Behavior that belongs in `core/prelude/` is hardcoded in C++ (`toolchain/check/` or `toolchain/lower/`), or a transitional `Core` interface/constraint exposes extra surface area that later breaks compatibility. |
| A6 | Unapproved semantic policy | The change silently bakes in an unsettled language rule (e.g., suppressing diagnostics on all non-trivial types) without design backing or a narrow, documented mechanism/policy seam. |
| A7 | Dual paths and flag bloat | A new CLI flag, boolean mode toggle, or secondary checking/lowering path is added where the canonical path should simply be fixed or made the default. |
| A8 | Negative maintenance ROI | Heavy custom infrastructure, speculative encapsulation for a narrowly used helper, or massive repetitive test scaffolds are added whose long-term maintenance cost exceeds their value. |

If **every** kill-switch A1–A8 passes:

-   In `mode=design-gate`, verify the design breaks work into small
    upstream-sized PRs (~400 C++ lines max per PR, clear invariant unit tests,
    zero `SKIP`-chasing) and proceed to Step 3.
-   In `mode=code-review`, proceed to Step 2 (Pass 1).

### Step 2: Pass 1 — Empirical upstream maintainer audit (`code-review` only)

Only execute Pass 1 if Pass 0 had **zero** failures. Audit all five categories
and report what fails:

#### C1. Compiler, cross-IR, and memory invariants

-   **Cross-IR ID and location hygiene:** Verify local-IR and source-IR
    `InstId`, `InstBlockId`, `ConstantId`, and `LocId` values are never mixed.
    Diagnostic emitters on the local IR must never receive raw source-IR
    locations without proper translation/import.
-   **ImportRef loading and caching contracts:** Verify that code which reads
    an imported instruction loads an unloaded `ImportRef` first
    (`LoadImportRef`), that resolving the same input returns the same cached
    ID, and that local data is read again after work that can add
    instructions, because an earlier lookup can have left a placeholder.
-   **Error-value and recovery integrity:** Any instruction can theoretically be
    an error instruction (`ErrorInst`). Handle `Error` alongside `Concrete`
    rather than crashing. On parse/check error recovery, preserve canonical
    shapes with error placeholders rather than bypassing finish handlers.
-   **Side-effect-free `CHECK`s and non-vacuous assertions:** Reject any `CHECK`
    or `DCHECK` containing side effects (including lazy importing or constant
    evaluation) because check-disabled builds must produce identical IR. Reject
    tautological assertions whose expected value is computed from the actual
    value right before comparing.
-   **No recursion in compiler passes:** Reject recursive traversals in
    `toolchain/check/`, `toolchain/sem_ir/`, and `toolchain/lower/`
    (`misc-no-recursion`); require explicit iterative worklists or stacks.
-   **Lifetime, ASan, and pointer stability:** Actively hunt for:
    -   Range-for over a temporary (`for (auto x : llvm::reverse(MakeVec()))`).
    -   Reliance on NRVO for correctness when small-buffer internal pointers
        would dangle on move.
    -   References, pointers, or `llvm::ArrayRef` / `std::span` invalidated by
        growing `SmallVector` or store tables (require `StableStack` or stable
        IDs).
    -   Cold-path allocations (e.g., eagerly creating `ImportIRInst` entries
        only needed if a diagnostic later fires).

#### C2. API, layering, and abstraction discipline

-   **No bloated "DRY" helpers or boolean mode flags:** Reject multi-parameter
    shared helpers that obscure call sites or branch on a `bool` parameter;
    prefer two small direct functions. Keep stateless helpers
    `static` inside `.cpp` files rather than member functions.
-   **Right abstraction boundary:** Never bake CI, GitHub, or fork orchestration
    concepts into reusable compiler or tooling scripts. Avoid broad external
    linkage names for narrowly used internal structs.
-   **Naming discipline before spread:** Stop misleading names or inconsistent
    abbreviations (two spellings of one word) before they spread across files.
    Use `Try*` prefixes for nullable/fallible functions. Avoid cryptic numeric
    names and unlabeled magic constants (such as raw ASCII hex codes).
-   **Docstring and error-return honesty:** Verify docstrings accurately match
    implementation bounds, invariants, and `None`/error return conventions
    shared by peer functions. Comments must describe what the code _is_, never
    narrate what used to be there.
-   **Cross-platform portability:** Keep `#ifdef`s inside function bodies rather
    than duplicating platform APIs. Reject an assumption about which builtin
    type a fixed-width typedef names: `int64_t` is `long` on Linux x86-64 and
    `long long` on macOS ARM64, and both are LP64.

#### C3. Performance and algorithmic soundness

-   **Cheap fast-path checks first:** Check whether a callee is
    compile-time-callable (or whether an early exit applies) _before_
    transforming arguments or allocating `InstBlock`s.
-   **Cache instead of re-evaluating:** Prefer importing/caching constant values
    via `ImportIRInst` over re-running full evaluation inside loops.
-   **Deduplication and asymptotics:** Avoid minting duplicate value-store
    entries on repeated lookups, and prefer clean $O(1)$ / power-of-two data
    structure growth over avoidable $O(\log n)$ overhead on hot paths.

#### C4. Test rigor and golden audit

-   **Test the actual claim:** Verify each test tests the real type or runtime
    object, not accidentally `typeof(T)` / `FacetType` or an unconstructible
    compile-time-only builtin. When testing that a type cannot be destroyed,
    check whether objects of that type can even be created.

-   **Minimal, non-repetitive tests:** Reject copy-pasted test files, duplicate
    helper libraries, and heavy preludes where `min_prelude/none` or inline
    types are clearer and faster.

-   **Explicit `TODO`s and diagnostic precision:** Every `todo_` test must
    explain _why_ it is a `TODO`. Inspect caret/range placement (catch carets
    drifting onto the previous token), duplicate diagnostics for a single error,
    and swallowed earlier syntax errors.

-   **Golden diff audit:** Apply
    [review_testdata_changes](../review_testdata_changes/SKILL.md) to every
    changed `// CHECK:` line — reject unexplained SemIR instructions or silent
    diagnostic downgrades.

-   **Adversarial holdout.** On a pull request whose own changes touch a file
    under `toolchain/` or `core/` other than documentation (`*.md`), write at
    least **one concrete program or test** for the trickiest case that the
    author's tests do not have (nested generics, a template with two specifics,
    two files, C++ on both sides, error recovery, destruction) and run it
    yourself on the reviewed head: [REVIEWER.md](REVIEWER.md) gives the
    commands. This is the part of the review that finds the most, so spend your
    time here. Quote the program, the command and the output.
    -   Decide what the design requires before you run it, and cite the
        specification. When the output differs, run it on `trunk` too: a wrong
        result that the change causes is a `BLOCKER`; one that `trunk` has as
        well is named under "Open". If `trunk` gives the same wrong result and
        the change claims to repair it, it is a `FIX`: the author corrects the
        claim and adds a known-failure program. But if the program with which
        the description shows the defect, or the same program with other names
        and values, stays wrong, that is a `BLOCKER`.
    -   When the head cannot be built because of the pull request, quote the
        error: that is a `BLOCKER`.
    -   A change of the compiler or the library gets no `PASS` without a
        program that ran on its head. When `kit.py` cannot build the head, start
        `Fork CI` by hand on its branch with the mode `gate`. Its Bazel job
        packs a kit also after a failed test. Use that (`--pr <n>`).

    For an upstream-sync merge the own changes are the resolution and the
    branch's own commits, (a) and (b) of Step 0.

#### C5. Harness and anti-Goodhart compliance

-   Audit every `ALLOW-ORACLE-CHANGE:` trailer, conformance program and
    `.diff.cpp` oracle edit for legitimacy, and each `[REVIEW]` note that the
    oracle guard printed in the lint job's log of the reviewed head.
-   Fork paperwork (`D-xxx`, `W-nnn`, `F-nnn`, `fork/*/plan.md`) inside
    `toolchain/` or `core/` comments, and AI model names anywhere other than in
    the lines that agent tooling adds, are `FIX` findings.
-   Not a finding: what a check of `Fork CI` on the head already reports, a
    number or a date on a status page, a `Touches:` or `Lock:` line, a missing
    record of an earlier step.

### Step 3: Emit mandatory structured verdict

A finding has one of three levels:

-   `BLOCKER`: the behaviour of the compiler, the library or the harness is
    wrong, or a test is wrong or missing whose result you cannot tell without
    it. So is a rule that lets a defect through, and a bullet set to `DONE` that
    does not meet rulebook R3, and a finding that must be repaired before the
    merge by a change of compiler or library code beyond a name, a comment or a
    leftover. The change needs another review after it.
-   `FIX`: it must be done before the merge and you need not see it again: a
    test to add whose result you have already observed, a comment or a document
    that says something false, a name, a leftover.
-   `MINOR`: optional. At most five of them.

Choose the verdict by these rules, in order:

1.  The change is too large or too mixed to audit (Step 0, item 5):
    `SPLIT_INTO_PREREQUISITES`.
2.  A kill-switch of Pass 0 triggered: `SPLIT_INTO_PREREQUISITES` when every
    failed row fails for a missing prerequisite, which a failed `A4` always
    does. Otherwise `REDESIGN_FROM_SCRATCH`: a failed `A3` always fails for
    another reason, so `A3` and `A4` together are `REDESIGN_FROM_SCRATCH`.
3.  Otherwise, in `mode=design-gate`: a brief that lacks the invariant, the
    data model or the upstream evidence it follows is `REDESIGN_FROM_SCRATCH`,
    with what is missing. A brief that has them and no workable split into
    small pull requests is `SPLIT_INTO_PREREQUISITES`. Any other brief is
    `APPROVE`; findings on its wording do not change that.
4.  Otherwise, in `mode=code-review`: `REVISE` when a finding is a `BLOCKER`,
    else `PASS`, with its `FIX` and `MINOR` findings.

[process.md](/fork/process.md) ("What a review allows") says what the author may
do with a record. When an earlier Code Review of this pull request ended in
`PASS` or `REVISE`, review what changed since then and whether its blockers (`MAJOR`
in an older record) are gone, and read the rest of the diff again only where the
changes reach it. After any other record, read the whole diff.

A record is at most 600 words, programs and output not counted. Say what must
change and why, once. End your review with the structure below, and leave out a
section that has nothing to say. In code-review mode give the Pass 0 table only
when a row fails; otherwise write `Pass 0: no kill-switch triggered.`, or `Pass
0: not evaluated` when you stopped before it.

```markdown
<!-- design-gate: verdict=APPROVE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->
(or in code-review mode:)
<!-- review: verdict=PASS | REVISE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->
Reviewed-Head: <the 40-character head commit SHA that was reviewed>

## Pass 0: Ground-Up Architectural Gate

| ID | Check | Status | Evidence |
| --- | --- | --- | --- |
| A1 | Wrong type / IR shape | PASS/FAIL | ... |
(A1 to A8, one sentence of evidence each, without a pipe character.)

Cause: why the defect or the gap exists, and whether this change removes it.
(Only for a change of the compiler or the library, also without findings.)

## Findings
- [BLOCKER|FIX|MINOR] `path/to/file.cpp:42`: what is wrong, the evidence, and
  what to do.

## Ground-Up Re-Approach / Prerequisite Split
(Whenever the verdict is REDESIGN_FROM_SCRATCH or SPLIT_INTO_PREREQUISITES: the
upstream-aligned data model, or the prerequisite pull requests in order.)

## Adversarial Holdout Test
(Code review, when C4 asks for one: the program, what the design requires, the
command and the output of your run.)

## Measured, Not Measured, Open
(What you ran and observed, what you could not check, and what stays open.)
```
