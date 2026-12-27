// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH in-place assignment skips the old C++ field destructor
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   5
//   5
//   11
//   0
//
// H has no destructor of its own. The sum of the live C++ payloads
// must change from 2 to 5 when the old member dies, then to 0 at exit.
// Both right operands construct a fresh Resource.

import Core library "io";
import Cpp inline '''c++
inline int total = 0;
struct Resource {
  int n;
  explicit Resource(int n) : n(n) { total += n; }
  Resource(const Resource& other) : n(other.n) { total += n; }
  ~Resource() { total -= n; }
};
''';

class H(T: type) { var c: Cpp.Resource; var tag: i32; }

fn Replace[T: type](ref h: H(T), n: i32) {
  h = {.c = Cpp.Resource.Resource(n), .tag = 11};
}

fn Use() {
  var h: H(i32) = {.c = Cpp.Resource.Resource(2), .tag = 3};
  Core.Print(Cpp.total);
  Replace(ref h, 5);
  Core.Print(Cpp.total);
  Core.Print(h.c.n);
  Core.Print(h.tag);
}

fn Run() -> i32 {
  Use();
  Core.Print(Cpp.total);
  return 0;
}
