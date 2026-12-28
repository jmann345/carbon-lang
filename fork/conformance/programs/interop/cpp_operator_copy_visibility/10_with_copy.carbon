// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "with_copy";

import Cpp inline '''c++
struct Offset {
  int n;
  explicit Offset(int i) : n(i) {}
  Offset(const Offset&) = delete;
};
inline Offset Clone(const Offset& x) { return Offset(x.n); }
struct Total {
  int n;
  explicit Total(int i) : n(i) {}
  int operator+(Offset&& y) const { return n + ++y.n; }
  int operator+(const Offset&& y) const { return 100 + n + y.n; }
};
''';
import library "generic";

impl Cpp.Offset as Core.Copy {
  fn Op(self) -> Self { return Cpp.Clone(self); }
}

fn WithCopy(n: i32) -> i32 {
  var x: Cpp.Total = Cpp.Total.Total(n);
  var y: Cpp.Offset = Cpp.Offset.Offset(21);
  return Checked(x, y);
}
