// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// KNOWN-FAIL: OUTPUT-MISMATCH a forwarding constructor writes through an immutable binding
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   42
//   42
//   40
//   0
//
// K's implicit copy constructor takes const K&. The forwarding constructor
// would instead win on a mutable lvalue, despite that simple implicit copy.

import Core library "io";
import Cpp inline '''c++
inline int steals = 0;
struct K {
  int n = 40;
  K() = default;
  template<class T> K(T&& k) : n(140) { ++steals; k.n = -1; }
};
struct L {
  int Read(K k) const { return k.n + 2; }
  int operator+(K k) const { return k.n + 2; }
};
inline int Plain(K k) { return k.n + 2; }
inline int Steals() { return steals; }
''';

fn Compare(x: Cpp.L, y: Cpp.K) -> i32 { return x + y; }

fn Run() {
  var x: Cpp.L = Cpp.L.L();
  let y: Cpp.K = Cpp.K.K();
  Core.Print(Cpp.Plain(y));
  Core.Print(x.Read(y));
  Core.Print(Compare(x, y));
  Core.Print(y.n);
  Core.Print(Cpp.Steals());
}
