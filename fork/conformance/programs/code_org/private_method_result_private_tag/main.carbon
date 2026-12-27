// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   207
//   105
//
// Each library has its own private Tag. The Cell made in "caller" is
// destroyed first. The result of Holder.Get uses the Tag from "leaf".

import library "caller";

fn Run() { Check(); }
