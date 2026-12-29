// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   8
//   41
//   7
//   61
//
// A user-defined copy must run once. The stored address must continue to
// point at the object. A byte transfer from a temporary would break that.

import Core library "io";
import Cpp inline '''c++
struct Guard {
  const Guard* address;
  int n;
  signed char m;
  explicit Guard(int v) : address(this), n(v), m(v + 1) {}
  Guard(const Guard& src) : address(this), n(src.n + 10), m(src.m) {}
  Guard& operator=(const Guard&) = delete;
  ~Guard() {}
};
struct Derived : Guard {
  signed char next;
  Derived(int n, int tag) : Guard(n), next(tag) {}
};
inline Guard* Base(Derived* p) { return p; }
inline int Read(const Derived& d) { return d.address == &d ? d.n : -1; }
''';

fn Set[T: Core.Copy](dst: T*, src: T*) { *dst = *src; }

fn Run() -> i32 {
  var dst: Cpp.Derived = Cpp.Derived.Derived(1, 41);
  var src: Cpp.Derived = Cpp.Derived.Derived(7, 61);
  Set(Cpp.Base(&dst).Get(), Cpp.Base(&src).Get());
  Core.Print(Cpp.Read(dst));
  Core.Print(dst.m as i32);
  Core.Print(dst.next as i32);
  Core.Print(Cpp.Read(src));
  Core.Print(src.next as i32);
  return 0;
}
