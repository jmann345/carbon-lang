// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   11
//
// Neither Worker is named here. Apply deduces the private class through
// the relay and must call the matching implementation of the public Op.

import Core library "io";
import library "iface";
import library "relay";

fn Apply[T: Op](unused x: T) -> i32 { return T.Do(7, 4); }

fn Run() {
  Core.Print(Apply(GetB()));
  Core.Print(Apply(GetA()));
}
