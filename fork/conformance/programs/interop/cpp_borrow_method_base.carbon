// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: OUTPUT-MISMATCH the mutable base constructor writes the source of a copy
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   42
//   42
//   30
//   3
//
// The source has no declared constructors, but the target Base has two
// different copies. Each parameter must be copied from const exactly once.

import Core library "io";
import Cpp inline '''c++
inline int copies = 0;
struct Base {
  int n = 30;
  Base() = default;
  Base(Base& b) : n(140) { b.n = -1; }
  Base(const Base& b) : n(b.n + 10) { ++copies; }
};
struct Derived : Base {};
struct L {
  int Read(Base b) const { return b.n + 2; }
  int operator+(Base b) const { return b.n + 2; }
};
inline int Plain(Base b) { return b.n + 2; }
inline int Copies() { return copies; }
''';

fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}

fn Run() {
  var x: Cpp.L = Cpp.L.L();
  let y: Cpp.Derived = Cpp.Derived.Derived();
  Core.Print(Cpp.Plain(y));
  Core.Print(x.Read(y));
  Core.Print(Checked(x, y));
  Core.Print(y.n);
  Core.Print(Cpp.Copies());
}
