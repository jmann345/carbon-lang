// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   5
//   6
//
// An `impl` in an impl file is fine if one of the names in it is declared there
// ("Orphan rule" in docs/design/generics/details.md). Here that is the interface
// of an associated constant of `.Self`, or the type that a `==` constraint
// compares with. A C++ name belongs to no Carbon file.

import library "names";

fn Run() { PrintIds(); }
