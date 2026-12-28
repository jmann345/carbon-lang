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
| How does our output differ from upstream's own tests? | [upstream_tests.txt](/fork/upstream_tests.txt), with a reason for each other error; `grep WORSE` in it for messages to repair |
| How far behind upstream are we? | `git log --oneline origin/trunk..FETCH_HEAD` after a `git fetch` of upstream's `trunk` ([AGENTS.md](/AGENTS.md)) |

## Goal: a Working 0.1 Core on Linux

Google's 0.1 is a list of topics and no specification. The fork first finishes
the part that Google's design pages define and that a program can check:

-   **Core:** packages, libraries and code in several files; classes,
    inheritance and operators; functions, loops, `match` and `choice`; checked
    generics; numbers, strings, arrays, tuples and `Optional`; using C++
    functions, classes and common `std` types, and basic calls from C++.
-   **Later**, an order and not a ban: macOS and Windows, C++20 concepts,
    exporting templates to C++, advanced variadics and templates, exceptions,
    `?` and `Core.Result`, the full design of memory safety.

The core is done when it has no known failure, three real C++ programs ported to
Carbon give the same output without memory errors, and a model that didn't write
the code finds no serious defect with programs written from the design pages.

## Next Actions, in Order

1.  **Shared causes before single cases.** Many known failures come from a few
    places in the compiler. Before other known failures, take:
    -   **Assignment** doesn't destroy the old value, in plain Carbon too
        (`types/class_assign_destroys_old_value`). PR 264 has the analysis;
        its first step is small and follows `docs/design/assignment.md`. The
        gate rejected the design of the rest.
    -   **Copy and destruction** where Carbon and C++ meet: PRs 263 and 265,
        then the copy of adapters in the order that the gate of PR 276 gives.
    -   **One vtable format** for both languages: PR 250, an approved design.
    -   **The same entity in several files:** names, `impl`s and types that an
        importing file sees differently. PR 238, and PR 246, an approved
        design. PRs 293 to 306 repaired many such crashes one by one: look for
        their shared cause before the next one.
2.  **Wrong results without an error.** Known failures with `RUN-FAIL` or
    `OUTPUT-MISMATCH` first: such a program compiles, runs and lies.
3.  **Crashes and rejected programs:** the other known failures, the core before
    the rest. Small and documented: `==` of structs, `auto` as the type of a
    local, the default `+=`, and what an interface requires (`require impls`).
    No new features for `?` and `Core.Result`, which are the fork's own design
    and may differ from Google's. Repairs there are fine.
4.  **Upstream sync** at least every two weeks. A sync goes before other work.
    Differences that it has to keep are named in the messages of the earlier
    merge commits (`git log --merges --grep=Upstream`). Take upstream's #8298 as
    soon as it lands: until then C++ does not destroy a field of a generic class
    in an exported Carbon class (`interop/cpp_destroys_generic_field`).
5.  **Milestone bullets that no program covers yet**, below.
6.  **macOS**, after Linux works: run `deep-verify` until its macOS job gets a
    runner. The last result is from 2026-12-14, on `1e8949210`.

## Open Milestone Work

Each item is one or more small pull requests that start with a conformance
program. A closed pull request named here is a reference and not a base.

-   **C++ calls into Carbon:** interface members (PR 188), postfix `++` and
    `--`, an `operator[]` that returns a reference, non-member operators, and
    default members such as `!=`; fields of generic classes and adapters are not
    destroyed.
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
-   **Templates:** destroy temporaries in expanded arguments and conditional
    arms. Match the cleanup order of nested calls to their initialization.
    Expanded statements with concrete cleanups still need PR 257.
-   **Library and packaging:** building, caching and linking the Core library in
    `carbon link` (PR 74), the CMake modules and `CarbonConfig.cmake` (PR 75).
-   **Safety:** the design of safe Carbon at the C++ boundary (`F-013`), the one
    bullet that is `MISSING`.
-   **Evidence:** the C++17 differential programs of PR 76, in small batches;
    Windows.
