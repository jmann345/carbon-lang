// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//   4
//
// The first method argument follows the explicit receiver in the C++ type.
// Both the explicit and defaulted tails must leave that argument by reference.

import Core library "io";
import Cpp inline '''c++
struct Box {
  void Set(this Box&, int& x, int n = 4) { x = n; }
};
''';

fn Run() {
  var box: Cpp.Box = Cpp.Box.Box();
  var x: i32 = 1;
  box.Set(ref x, 9);
  Core.Print(x);
  box.Set(ref x);
  Core.Print(x);
}
