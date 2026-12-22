<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Carbon 0.1 Fork Workspace (`fork/`)

This directory holds the lean governance, CI, and conformance harness for
`jmann345/carbon-lang`'s push toward Carbon's 0.1 milestone.

## Layout

-   [STATUS.md](STATUS.md) — Where to look, and the next actions in order.
-   [rulebook.md](rulebook.md) — The 10 rules.
-   [LESSONS.md](LESSONS.md) — Upstream Carbon engineering idioms versus fork
    anti-patterns, plus toolchain gotchas.
-   [process.md](process.md) — From an idea to `trunk`, and what a review
    allows.
-   [decision-log.md](decision-log.md) — The design choices that upstream has
    not made.
-   [devkit/](devkit/kit.py) — `kit.py` builds and tests the toolchain in a
    session, without Bazel.
-   [gap-analysis.md](gap-analysis.md) — Status table of all 56 official 0.1
    milestone bullets (parsed directly by `fork/conformance/runner.py`).
-   [ci/](ci/README.md) — `check_oracle_integrity.py` (anti-Goodhart and
    monotonic scoreboard gate), `tracked_workflows.txt`, and an optional
    untested Google Cloud Build backup (`cloudbuild.yaml`, `Dockerfile`; primary
    CI is GitHub-hosted `.github/workflows/fork_ci.yaml`).
-   [conformance/](conformance/README.md) — Executable 0.1 conformance suite
    (`runner.py`, the Carbon programs with their C++17 `.diff.cpp` versions, and
    the tracked baseline `out/scoreboard.json`).
-   `design-sprint/` — Six original option papers referenced by `docs/design/`.
-   `designdocs/` & `evaluator/` — Sample checkers and fixtures run by
    `runner.py --self-test`.
-   `register/` — Upstream drift quote/grep check tables.
-   `inventory/` — Work-item ID ledger (`work-items.json`).
-   `tools/carbonbuild/` — Temporary Bazel-free container build scripts (to be
    retired once upstream sync step 1 passes `Fork CI`).

Historical `fork/<lane>/plan.md` citations and pre-reset rulebook numbers
(`R11` to `R33`) referenced in older comments and commits resolve at
`git show cb7821735:<path>`.
