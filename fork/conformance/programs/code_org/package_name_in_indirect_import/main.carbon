// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   207
//   105
//
// Relay imports the public Atlas.Mark. Its name is not visible to "caller",
// which has a private Mark of its own. The two Cell types have different
// destructors, even when "caller" sees both through the same package name.

import Atlas library "caller";

fn Run() { Atlas.Check(); }
