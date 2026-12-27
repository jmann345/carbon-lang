// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   122
//   1222
//   2
//
// Assigning a live object can succeed even when initializing a new object
// from the same source would require a deleted copy constructor.

import Core library "io";
import Cpp inline '''c++
struct AssignOnly {
  int n;
  explicit AssignOnly(int n) : n(n) {}
  AssignOnly(const AssignOnly&) = delete;
  AssignOnly& operator=(const AssignOnly& src) {
    n = n * 10 + src.n;
    return *this;
  }
};
''';

fn Set[T: Core.Assign](ref dst: T, src: T) { dst = src; }
fn Replay[template T: type](ref dst: T, src: T) { dst = src; }

fn Run() -> i32 {
  var a: Cpp.AssignOnly = Cpp.AssignOnly.AssignOnly(1);
  var b: Cpp.AssignOnly = Cpp.AssignOnly.AssignOnly(2);
  a = b;
  Core.Print(a.n);
  Set(ref a, b);
  Core.Print(a.n);
  Replay(ref a, b);
  Core.Print(a.n);
  Core.Print(b.n);
  return 0;
}
