// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// The shared namespace does not make either private Worker visible to
// the other library. Each impl must retain the identity of its class.

import Core library "io";
import library "a";
import library "b";

fn Run() {
  Core.Print(CallA());
  Core.Print(CallB());
}
