// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   207
//   105
//
// Relay uses Holder without looking up Get. When "caller" first uses Get,
// its return type still names the Tag from "leaf". The local Cell with
// the private Tag is destroyed first.

import Atlas library "caller";

fn Run() { Atlas.Check(); }
