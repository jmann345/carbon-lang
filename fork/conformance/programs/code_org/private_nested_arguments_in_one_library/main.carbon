// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   11
//
// Both private outer classes have the same owning library. The caller
// deduces the two nested types without naming either outer class.

import Core library "io";
import library "tags";

fn Read[template T: type](x: T) -> i32 { return x.value; }

fn Run() {
  Core.Print(Read(MakeRight()));
  Core.Print(Read(MakeLeft()));
}
