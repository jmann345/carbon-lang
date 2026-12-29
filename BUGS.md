# Bugs

<!--
Part of the Carbon Language project, under the Apache License v2.0 with LLVM
Exceptions. See /LICENSE for license information.
SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
-->

What a daily search of the code found. The owner, `jmann345`, asked for this on
2026-12-28: finding is separate from fixing, so that patterns show which would
be missed if each bug was solved on its own.

## How this works

1.  **Once a day** an agent searches one area for bad patterns and adds what it
    finds here. It fixes nothing. It takes the area that was searched least
    recently.
2.  **Every 3 days** the entries are read together. The result is a short list
    of patterns, each with its entries, the structural cause that they suggest,
    and what to change. The owner is asked for direction before anything starts.
3.  **After 24 hours without an answer** the session that asked decides, writes
    the decision under [Pattern reviews](#pattern-reviews), and starts the work
    by the usual [process](/fork/process.md).

**Don't fix an entry on its own.** Wait for the pattern review. If work that has
started already removes an entry, note that in the entry.

A cause that explains three or more failing programs also goes into
[causes.toml](/fork/causes.toml), as before.

## Entries

Newest last. Numbers are never used again. Each entry has:

-   **Where:** file and function.
-   **Pattern:** what is bad about the code, in general terms.
-   **Effect:** what goes wrong for a program, or "none known".
-   **Evidence:** the program that was run and its output, or "read only".
-   **Like:** other entries or places with the same pattern.

None yet.

## Areas searched

| Date | Area | Entries |
| ---- | ---- | ------- |

## Pattern reviews

None yet. The first one is due on 2026-12-31.
