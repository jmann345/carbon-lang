// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: COMPILE-FAIL the checked call requires Copy before the impl is visible
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   141
//   141
//
// The first use of Checked precedes the Copy impl. The const overload
// remains viable at both uses.

import Core library "io";
import Cpp library "<utility>";

inline Cpp '''c++
struct Offset {
  int n;
  explicit Offset(int i) : n(i) {}
  Offset(const Offset&) = delete;
};
inline Offset Clone(const Offset& x) { return Offset(x.n); }

struct Total {
  int n;
  explicit Total(int i) : n(i) {}
  int operator+(Offset&& y) const { return n + std::exchange(y.n, 0) + 1; }
  int operator+(const Offset&& y) const { return 100 + n + y.n; }
};
''';

fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}

fn Before(x: Cpp.Total, y: Cpp.Offset) -> i32 { return Checked(x, y); }

impl Cpp.Offset as Core.Copy { fn Op(self) -> Self { return Cpp.Clone(self); } }

fn After(x: Cpp.Total, y: Cpp.Offset) -> i32 { return Checked(x, y); }

fn Run() {
  var x: Cpp.Total = Cpp.Total.Total(20);
  var y: Cpp.Offset = Cpp.Offset.Offset(21);
  Core.Print(Before(x, y));
  Core.Print(After(x, y));
}
