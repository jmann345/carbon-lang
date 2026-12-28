// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a temporary in an arm of an `if` expression is destroyed at the end of the arm
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   1
//
// A temporary lives until the end of its statement, also one that is made in an
// arm of an `if` expression. So a pointer into it is valid in the call. The same
// expression prints 1 in C++.

import Core library "io";
import Cpp inline '''c++
struct Buffer {
  int n;
  Buffer(int n) : n(n) {}
  Buffer(const Buffer&) = delete;
  ~Buffer() { n = -99; }
  const int* Get() const { return &n; }
};
inline int Load(const int* p) { return *p; }
''';

fn Run() -> i32 {
  var first: bool = true;
  Core.Print(Cpp.Load(Cpp.Buffer.Buffer(3).Get()));
  Core.Print(Cpp.Load(
      if first then Cpp.Buffer.Buffer(1).Get() else Cpp.Buffer.Buffer(2).Get()));
  return 0;
}
