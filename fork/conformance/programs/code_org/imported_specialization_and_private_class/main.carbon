// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// KNOWN-FAIL: OUTPUT-MISMATCH a private class in the caller changes which destructor runs for an indirectly imported specialization
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   207
//   105
//
// The wrapper field names the public Mark in "leaf". Destroying the
// caller's own Cell first must not cause the field to use its destructor.

import Atlas library "caller";

fn Run() { Atlas.Check(); }
