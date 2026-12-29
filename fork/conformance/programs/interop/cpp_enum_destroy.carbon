// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a concrete enum local skips its Carbon destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   7
//   9
//
// A checked generic and a concrete function each own one local.
// The imported enum has no subobjects, but its Carbon destructor runs.

import Core library "io";
import Cpp inline '''c++
enum class Tag : int { First = 3, Second = 7 };
''';

impl Cpp.Tag as Core.DestroyImpl {
  fn Op(ref self) { Core.Print(self as i32); }
}

fn Checked[T: Core.Copy & Core.Destroy](value: T) {
  var unused item: T = value;
}

fn Concrete() {
  var unused item: Cpp.Tag = Cpp.Tag.Second;
}

fn Run() {
  Checked(Cpp.Tag.First);
  Concrete();
  Core.Print(9);
}
