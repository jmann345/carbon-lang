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
    returned text verbatim as a pull-request comment, without editing
    or shortening it. It posts every record that comes back, and it asks again
    only after something changed that the last record judged.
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
    second level outside a code fence, or to the end of the description. The
    record quotes that section in full, and the quoted text is the approved
    design. A description without the section has no brief (Step 3, rule 3).
    Emits one of:
    -   `<!-- design-gate: verdict=APPROVE -->`
    -   `<!-- design-gate: verdict=SPLIT_INTO_PREREQUISITES -->`
    -   `<!-- design-gate: verdict=REDESIGN_FROM_SCRATCH -->`
2.  **Code Review (`mode=code-review`):** Invoked _after_ implementation on the
    full diff against `origin/trunk` and, when the pull request has a Design
    Gate, on the brief quoted in its latest `APPROVE` record. Emits one of:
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
2.  In `design-gate` mode, look at what the pull request already changes
    (`git diff --stat origin/trunk...<head> -- toolchain core`). Code under
    `toolchain/` or `core/` that is there before the gate is named in the
    findings and earns the design no credit. A new gate for a brief that
    changed after an `APPROVE` is judged the same way: the code that the
    earlier record allowed is named as such.
3.  In `code-review` mode, inspect the complete diff
    (`git diff origin/trunk...<head>`) and every modified golden/testdata file.
    Verify the implementation actually matches the approved design brief rather
    than silently drifting into a hack.
    -   **No Design Gate.** When the pull request's own changes touch a file
        under `toolchain/` or `core/` other than documentation (`*.md`), it is
        not an upstream-sync merge, and no `APPROVE` record is on it, list
        that as a `MAJOR` finding: rulebook R6 puts the gate before the code.
        The review still runs in full. The author clears the finding with a
        Design Gate of the brief, which gives the design no credit for the
        code (item 2).
    -   **Brief changed after the gate.** When the `## Design brief` section
        of the description has changed since the latest `APPROVE` record
        quoted it, list that as a `MAJOR` finding: a change to that section
        needs a new gate. The review still runs in full, on the quoted brief.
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
4.  Check the PR description / design brief quality:
    -   Must explain _why_ the change exists and what invariant it establishes.
    -   Reject infrastructure chatter ("CI/prek passed", "all tests pass") in
        commit or PR descriptions — passing CI is a baseline expectation. A
        measurement the design depends on, with what was observed and where,
        is evidence and not chatter. The closing section that rulebook R10
        requires (measured, not measured, open) is where such evidence goes;
        a bare statement there that checks passed is not required by R10 and
        is not evidence.
    -   Reject bloated descriptions that restate the diff line-by-line instead
        of clarifying intent.
5.  Check PR scope and decomposition:
    -   If a PR mixes orthogonal refactors, unrelated test dumps, or multiple
        features into a diff too large to audit without skimming, stop and
        require splitting it into small, single-concern PRs.
    -   If overlapping changes exist across stacked or parallel PRs without one
        authoritative PR, reject until deduplicated. A PR past the 168 hours of
        rulebook R4 holds no lock (R8) and does not count as one of them.
    -   If the description names a PR that this one continues (rulebook R4),
        read that PR's last review record and say in your findings what this
        one cut. A `MAJOR` or `BLOCKER` finding of that record that still
        holds for this diff is a finding here, at the same severity.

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
and record an explicit `PASS` or `FAIL` for each:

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

-   **Unit tests and adversarial holdout:** Verify C++ `*_test.cpp` coverage for
    new compiler invariants. Before `PASS` on a pull request whose own changes
    touch a file under `toolchain/` or `core/` other than documentation
    (`*.md`), at least **one concrete adversarial holdout test** targeting the
    trickiest edge case (nested generics, cross-file import, error recovery, or
    non-trivial destruction) must have been run against the pull request's
    toolchain. Proposing a test is not enough, and you never build the
    toolchain yourself (rulebook R9). For an upstream-sync merge the own
    changes are the resolution and the branch's own commits, (a) and (b) of
    Step 0; when they touch no such file, the holdout section says so and
    quotes `git show --remerge-diff --stat <merge>`. There are two sanctioned
    ways:
    1.  **In the pull request, over two reviews.**
        -   _This review_ writes the test in the "Adversarial Holdout Test"
            section: its path, its source, and for each case the behaviour the
            design requires (what is diagnosed and where, or what the program
            prints). For a `file_test` give the Carbon source without
            `// CHECK:` lines: those come from `Fork CI` in `mode=autoupdate`,
            never from you and never by hand (rulebook R3). For a conformance
            program give the whole file with its `EXPECT-*` lines. List the
            request as a `MAJOR` finding and return `REVISE`. The first
            `REVISE` of a pull request whose only `BLOCKER` or `MAJOR` finding
            is this request does not count toward the cap of rulebook R6; a
            later request for another test is a fix round like any other.
        -   _The author_ adds the source as given and generates the
            `// CHECK:` lines with `mode=autoupdate`. An author who thinks a
            required behaviour is wrong does not change the test to pass: the
            reply says so and cites the specification. The next reviewer rules
            on it: either the test stands as given, or the record gives the
            corrected expectation and the author applies that.
        -   _The next review_ finds the request in the latest earlier record
            that made one ([REVIEWER.md](REVIEWER.md) gives the command). The
            request is a claim like everything in an earlier record: a test
            that targets no hard case is said to be one, and replaced.
            Otherwise the review confirms that the source in the diff is the
            one that was given, audits the generated `// CHECK:` lines or the
            conformance result against the required behaviour, confirms that
            the Bazel job is green on the reviewed head, and quotes its
            check-run id.
    2.  **With a toolchain someone else built from the reviewed head**, when
        one is available to you. No `Fork CI` run publishes one today. Run
        the test in a temporary directory outside the repository and quote
        the command and its output.

    If neither is possible the verdict is `REVISE`, never a `PASS` with a test
    that was not run.

#### C5. Harness and anti-Goodhart compliance

-   Audit every `ALLOW-ORACLE-CHANGE:` trailer, conformance program and
    `.diff.cpp` oracle edit for legitimacy, and each `[REVIEW]` note that the
    oracle guard printed in the lint job's log of the reviewed head.
-   Reject any fork paperwork (`D-xxx`, `W-nnn`, `F-nnn`, `fork/*/plan.md`)
    inside `toolchain/` or `core/` comments.
-   Reject AI model names in code, comments, documentation, pull-request text
    and commit message bodies (rulebook R10). Exempt are the attribution lines
    that agent tooling adds to a commit, a description or a comment
    (`Co-Authored-By:`, a session link, a generated-by footer), and the
    session or lane identifier that [fork/process.md](/fork/process.md) asks
    authors for.

### Step 3: Emit mandatory structured verdict

A finding is a `BLOCKER` or a `MAJOR` when it must be resolved before the
change may merge, and a `MINOR` when it need not be.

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
    `APPROVE`; findings on its wording (Step 0, item 4) do not change that.
4.  Otherwise, in `mode=code-review`: `PASS` only when `A1` to `A8` and `C1` to
    `C5` are all `PASS` and no finding is a `BLOCKER` or a `MAJOR`. A `PASS`
    may carry `MINOR` findings. Anything else is `REVISE`.

What a record covers:

-   A Code Review record covers the pull request's own diff at the reviewed
    head, `git diff $(git merge-base origin/trunk <head>) <head>`. It covers a
    later head when the reviewed commit is an ancestor of that head and the own
    diff has the same id at both commits. The id of a commit is the first field
    that
    `git diff $(git merge-base origin/trunk <commit>) <commit> | git patch-id --verbatim`
    prints, with both ids computed in one clone. That comparison is the whole
    rule: a head with the same id keeps the record and a head with another id
    needs a new review, whichever commits lie between. An empty commit leaves
    the id as it was. A merge of `trunk` can change it without any conflict, so
    compute the id after a merge.
-   A Design Gate record covers the brief it quotes: the `## Design brief`
    section as it was when it was reviewed. A change to that section needs a
    new gate. A new head needs none, and neither does an edit of the
    description outside the section.

Always end your review with the exact structure below. Never omit the verdict
comment tag, the `Reviewed-Head` and `Skill-Blob` lines or the Pass 0 table.
`Skill-Blob` is the blob of this file that you executed, from
`git rev-parse origin/trunk:.agents/skills/upstream_maintainer_review/SKILL.md`:
it shows a reader which version of the procedure produced the record, and a
`PASS` counts only when its blob is one this file had on `trunk`
([fork/process.md](/fork/process.md), "Which `PASS` counts"). Write each
Pass 0 evidence cell without a `|` character, which would split the table row.
Keep every heading of the structure. Under a heading that does not apply to
this review, write the one line `Not applicable: <reason>.` Two headings
differ. Pass 1 takes the line that the structure gives under it. The holdout
section of an upstream-sync merge that needs no holdout test (C4) takes the
`Not applicable` line and, under it, the quote that C4 asks for.

```markdown
<!-- design-gate: verdict=APPROVE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->
(or in code-review mode:)
<!-- review: verdict=PASS | REVISE | SPLIT_INTO_PREREQUISITES | REDESIGN_FROM_SCRATCH -->
Reviewed-Head: <the 40-character head commit SHA that was reviewed>
Skill-Blob: <the 40-character blob SHA of the skill that was executed>

## Pass 0: Ground-Up Architectural Gate

| ID | Check | Status | Evidence |
| --- | --- | --- | --- |
| A1 | Wrong type / IR shape | PASS/FAIL | ... |
| A2 | Symptom patch over data model | PASS/FAIL | ... |
| A3 | Benchmark-maxxing / test chasing | PASS/FAIL | ... |
| A4 | Detour around prerequisites | PASS/FAIL | ... |
| A5 | Compiler hardcoding vs. `Core` | PASS/FAIL | ... |
| A6 | Unapproved semantic policy | PASS/FAIL | ... |
| A7 | Dual paths and flag bloat | PASS/FAIL | ... |
| A8 | Negative maintenance ROI | PASS/FAIL | ... |

(When the review stopped at Step 0 because the change could not be audited,
write NOT EVALUATED as the status of each row, with that reason.)

## Pass 1: Empirical Upstream Audit
(In design-gate mode write "Not run: design-gate mode." In code-review mode
write "SHORT-CIRCUITED BY PASS 0 FAILURE — fix architecture first." if any
A1-A8 failed or was not evaluated; otherwise one list item for each of C1 to
C5, starting `**C1 PASS.**` or `**C1 FAIL.**`, with concrete evidence.)

## Findings
- [REDESIGN|SPLIT|BLOCKER|MAJOR|MINOR] `path/to/file.cpp:42`: evidence-backed
  issue and exact required fix.

## Ground-Up Re-Approach / Prerequisite Split
(Mandatory whenever verdict is REDESIGN_FROM_SCRATCH or
SPLIT_INTO_PREREQUISITES: specify the exact upstream-aligned data model or
ordered prerequisite PRs to land first.)

## Reviewed Brief
(Design-gate mode only: the `## Design brief` section of the description as
you reviewed it, from its heading line to its last line, quoted inside a code
fence that is longer than any run of backticks in the section and at least
four backticks long. This is the design that an APPROVE approves.)

## Adversarial Holdout Test
(Mandatory in code-review mode whenever C4 requires a holdout test. Either the
test you ask the author to add: its path, its source and the behaviour each
case must show. Or the test that was run: its path in the diff with the id of
the green Bazel check run on the reviewed head, or the command and the quoted
output of your own run. A PASS for such a diff is a valid record only when
this section gives the test that was run: an empty section, a
`Not applicable` line or a test that is only asked for does not make one.)

## Measured, Not Measured, Open
(What you ran and observed, what you could not check, and what stays open:
the closing section that rulebook R10 asks of every report.)
```
