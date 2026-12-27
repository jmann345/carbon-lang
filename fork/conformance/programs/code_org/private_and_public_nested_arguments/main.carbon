// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   207
//   105
//
// Only Mine is private. Its Cell(Mine.Tag) prints 207 before the
// indirectly imported Cell(Out.Tag) from the leaf prints 105.

import Atlas library "caller";

fn Run() { Atlas.Check(); }
