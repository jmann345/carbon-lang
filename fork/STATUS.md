<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

# Fork Status

Keep this file under 100 lines: what is next, and nothing that a command can
print. `git log` holds the history.

## Where to Look

| Question | Answer |
| --- | --- |
| Is `trunk` green? What is in progress? | `Gate Result` on the head of the last merged pull request; the open pull requests |
| Which 0.1 goals are met? | [gap-analysis.md](/fork/gap-analysis.md), one row for each of the 56 milestone bullets |
| Which defects are known? | `grep -rl '^// KNOWN-FAIL' fork/conformance/programs`: each program states the right result and says what is wrong |
| How many programs pass? | `python3 -B fork/devkit/kit.py conformance`, or the end of the log of the last Bazel job |
| How far behind upstream are we? | `git log --oneline origin/trunk..FETCH_HEAD` after a `git fetch` of upstream's `trunk` ([CLAUDE.md](/CLAUDE.md)) |

## Next Actions, in Order

1.  **Wrong results without an error.** Known failures with `RUN-FAIL` or
    `OUTPUT-MISMATCH` first: such a program compiles, runs and lies. In work: a
    write through `ref` that reaches a copy, assignments that read their own
    target, moves from C++ `T&&` results, the storage of initializers in
    templates.
2.  **Crashes and rejected programs:** the other known failures.
3.  **Upstream sync** at least every two weeks. A sync goes before other work.
    Differences that it has to keep are named in the messages of the earlier
    merge commits (`git log --merges --grep=Upstream`). Take upstream's #8298 as
    soon as it lands: until then C++ does not destroy a field of a generic class
    in an exported Carbon class (`interop/cpp_destroys_generic_field`).
4.  **Milestone bullets that no program covers yet**, below.
5.  **macOS:** run `deep-verify` until its macOS job gets a runner. The last
    result is from 2026-12-14, on `1e8949210`.

## Open Milestone Work

Each item is one or more small pull requests that start with a conformance
program. A closed pull request named here is a reference and not a base.

-   **C++ calls into Carbon:** interface members that come from a `default fn`
    (such as `!=`), a generic interface or a generic impl (F-044), postfix `++`
    and `--`, an `operator[]` that returns a reference, and non-member
    operators; fields of generic classes and adapters are not destroyed.
-   **C++ classes in Carbon:** a virtual path through a Carbon class that is
    exported to C++; without `--share-cpp-ast`, a library that builds or extends
    a class of another library that has a C++ base; a Carbon override that is
    reached through a C++ base at a non-zero offset, which stops in
    `GetEnclosingAggregate`; overload sets beyond the
    `swap` that argument-dependent lookup finds, a member `swap`, and a fallback
    that moves (PR 80).
-   **Generics:** generic interfaces in deduction through deferred class calls
    (PR 83), templates across libraries (`W-250`), variadics with several packs
    or in classes (`W-013`), `template constraint` requirements.
-   **Matching:** `match` and refutable bindings on a choice or an `Int(N)` that
    depends on a template (PR 87), the `Core.Match` protocol and
    `Core.Optional` (PR 88).
-   **Templates:** temporaries that upstream's other delayed actions make while
    a specific is formed are never destroyed, for one in a pack expansion.
-   **Library and packaging:** building, caching and linking the Core library in
    `carbon link` (PR 74), the CMake modules and `CarbonConfig.cmake` (PR 75).
-   **Safety:** the design of safe Carbon at the C++ boundary (`F-013`), the one
    bullet that is `MISSING`.
-   **Evidence:** the C++17 differential programs of PR 76, in small batches;
    Windows.
