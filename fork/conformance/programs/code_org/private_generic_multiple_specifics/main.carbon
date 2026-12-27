// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2207
//   207
//   1207
//   207
//   2105
//   105
//   1105
//   105
//
// Each library supplies its own private Tag and three Cell destructors.
// The caller's objects die first. Each nested Cell also destroys its inner
// Cell after the outer destructor runs.

import library "caller";

fn Run() { Check(); }
