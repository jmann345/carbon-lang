// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   207
//   105
//
// Only "caller" uses Holder.Get. Its result still contains the private Tag
// from "leaf". The Cell of the public Tag in "caller" is destroyed first.

import library "caller";

fn Run() { Check(); }
