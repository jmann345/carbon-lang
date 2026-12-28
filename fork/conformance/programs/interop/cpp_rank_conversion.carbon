// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   103
//   40
//   3
//   103
//   40
//   3
//   103
//   40
//   3
//
// The nonconst conversion would write K and change the result to 204.

import Core library "io";
import Cpp inline '''c++
struct K {
  int n;
  K(int i) : n(i) {}
  K(const K&) = default;
  operator int() const { return n; }
  operator int() { return 100 + ++n; }
};
struct L {
  int n;
  L(int i) : n(i) {}
  L(const L&) = default;
  int operator+(int k) && { ++n; return 100 + k; }
};
''';

fn Direct(x: Cpp.L, y: Cpp.K) -> i32 { return x + y; }

fn Checked[U: type, T: Core.AddWith(U) where .Result = i32](x: T, y: U)
    -> i32 {
  return x + y;
}

fn Tmpl[template T: type, template U: type](x: T, y: U) -> i32 {
  return x + y;
}

fn Run() {
  var x: Cpp.L = Cpp.L.L(40);
  var y: Cpp.K = Cpp.K.K(3);
  Core.Print(Direct(x, y));
  Core.Print(x.n);
  Core.Print(y.n);
  Core.Print(Checked(x, y));
  Core.Print(x.n);
  Core.Print(y.n);
  Core.Print(Tmpl(x, y));
  Core.Print(x.n);
  Core.Print(y.n);
}
