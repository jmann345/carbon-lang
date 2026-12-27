// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//
// Set has an explicit object parameter. The next parameter must still
// bind to the caller's pointer so the assignment changes its target.

import Core library "io";
import Cpp inline '''c++
struct Box {
  int n;
  template <typename T>
  void Set(this Box& self, T&& p) { p = &self.n; }
};
''';

fn Run() {
  var box: Cpp.Box = Cpp.Box.Box();
  box.n = 4;
  var a: i32 = 1;
  var p: i32* = &a;
  box.Set(ref p);
  Core.Print(*p);
}
