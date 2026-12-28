// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a temporary in an arm of an `if` expression is destroyed at the end of the arm
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// A temporary lives until the end of its statement, also one that is made in an
// arm of an `if` expression. So a pointer into it is valid in the call. The
// program prints how many buffers exist during the call: 1, as in C++.

import Core library "io";
import Cpp inline '''c++
inline int buffers = 0;
struct Buffer {
  int n;
  Buffer(int n) : n(n) { ++buffers; }
  Buffer(const Buffer&) = delete;
  ~Buffer() { --buffers; }
  const int* Get() const { return &n; }
};
inline int CountBuffers(const int*) { return buffers; }
''';

fn Run() -> i32 {
  var first: bool = true;
  Core.Print(Cpp.CountBuffers(Cpp.Buffer.Buffer(3).Get()));
  Core.Print(Cpp.CountBuffers(
      if first then Cpp.Buffer.Buffer(1).Get() else Cpp.Buffer.Buffer(2).Get()));
  return 0;
}
