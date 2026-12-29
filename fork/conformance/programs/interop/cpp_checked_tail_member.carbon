// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   8
//   41
//   61
//
// The member may share its tail padding with the following field.
// Copy is available but assignment in C++ is deleted.

import Core library "io";
import Cpp inline '''c++
struct Guard {
  int n;
  signed char m;
  explicit Guard(int v) : n(v), m(v + 1) {}
  Guard(const Guard&) = default;
  Guard& operator=(const Guard&) = delete;
  ~Guard() {}
};
struct Holder {
  [[no_unique_address]] Guard guard;
  signed char next;
  Holder(int v, int tag) : guard(v), next(tag) {}
};
''';

fn Set[T: Core.Copy](dst: T*, src: T*) { *dst = *src; }

fn Run() -> i32 {
  var dst: Cpp.Holder = Cpp.Holder.Holder(1, 41);
  var src: Cpp.Holder = Cpp.Holder.Holder(7, 61);
  Set(&dst.guard, &src.guard);
  Core.Print(dst.guard.n);
  Core.Print(dst.guard.m as i32);
  Core.Print(dst.next as i32);
  Core.Print(src.next as i32);
  return 0;
}
