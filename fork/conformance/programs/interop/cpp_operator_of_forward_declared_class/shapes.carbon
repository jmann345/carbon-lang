// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
#ifndef BASE
#define BASE
class Base {
 public:
  int b = 7;
  int operator+(const Base& o) const { return 1000 + b + o.b; }
};
#endif
''';

class X;
class X { var v: i32; }
impl X as Core.AddWith(X) where .Result = i32 {
  fn Op(self, other: X) -> i32 { return self.v + other.v; }
}

class Derived;
class Derived { extend base: Cpp.Base; var v: i32; }
impl Derived as Core.AddWith(Derived) where .Result = i32 {
  fn Op(self, other: Derived) -> i32 { return self.v + other.v; }
}
