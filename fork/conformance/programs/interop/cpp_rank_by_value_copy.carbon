// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: OUTPUT-MISMATCH a by-value C++ parameter copies from a mutable reference and changes the source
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
// The ordinary parameter has the same type as the source. Copying it
// through K(K&) writes through a borrowed argument.

import Core library "io";
import Cpp inline '''c++
struct K {
  int n;
  K(int i) : n(i) {}
  K(const K&) = default;
  K(K& src) : n(100 + src.n) { src.n = -1; }
};
struct L {
  int n;
  L(int i) : n(i) {}
  L(const L&) = default;
  int operator+(K k) const { return 100 + k.n; }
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
