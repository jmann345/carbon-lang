<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Carbon 0.1 Fork Workspace (`fork/`)

This directory holds the lean governance, CI, and conformance harness for
`jmann345/carbon-lang`'s push toward Carbon's 0.1 milestone.

## Layout

-   [STATUS.md](STATUS.md) — Current `trunk` SHA, upstream merge-base, CI
    scoreboard, active PR lane locks, and prioritized next actions.
-   [rulebook.md](rulebook.md) — The 10 mandatory engineering and verification
    rules.
-   [LESSONS.md](LESSONS.md) — Upstream Carbon engineering idioms versus fork
    anti-patterns, plus toolchain gotchas.
-   [process.md](process.md) — Two-agent GitHub PR workflow and cross-review
    protocol.
-   [decision-log.md](decision-log.md) — Compact registry of active fork design
    decisions (`F-001` through `F-021`).
-   [gap-analysis.md](gap-analysis.md) — Status table of all 56 official 0.1
    milestone bullets (parsed directly by `fork/conformance/runner.py`).
-   [ci/](ci/README.md) — Optional Google Cloud Build fallback pipeline
    (`cloudbuild.yaml`, `Dockerfile`, on-demand golden autoupdate; primary CI is
    GitHub-hosted `.github/workflows/fork_ci.yaml`).
-   [conformance/](conformance/README.md) — Executable 0.1 conformance suite
    (`runner.py`, 241 Carbon programs, 39 C++17 `.diff.cpp` differential
    oracles).
-   `design-sprint/` — Six original option papers referenced by `docs/design/`.
-   `designdocs/` & `evaluator/` — Sample checkers and fixtures run by
    `runner.py --self-test`.
-   `register/` — Upstream drift quote/grep check tables.
-   `inventory/` — Work-item ID ledger (`work-items.json`).
-   `tools/carbonbuild/` — Temporary Bazel-free container build scripts (to be
    retired once `Fork CI` passes its first live run).
