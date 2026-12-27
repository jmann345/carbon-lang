// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1546546
//   1789789
//
// The leading digit comes from Root. The next three are the C++ calls
// to Left, Right and Extra, then the same three through Carbon. Leaf
// overrides only Left. Right was introduced by Middle and changed by
// Prior. Kept adds a virtual after both pairs. Again replaces all three.

import Core library "io";
import Cpp inline '''c++
struct Root {
  virtual int Kind() { return 1; }
  virtual ~Root() {}
};
''';

base class Middle {
  extend base: Cpp.Root;
  virtual fn Left(unused ref self) -> i32 { return 2; }
  virtual fn Right(unused ref self) -> i32 { return 3; }
}
base class Prior {
  extend base: Middle;
  override fn Right(unused ref self) -> i32 { return 4; }
}
fn Both(m: Middle*) -> i32 { return 10 * m->Left() + m->Right(); }

inline Cpp '''c++
struct Leaf : Carbon::Prior {
  int Left() & override { return 5; }
};
''';

base class Kept {
  extend base: Cpp.Leaf;
  virtual fn Extra(unused ref self) -> i32 { return 6; }
}
base class Again {
  extend base: Kept;
  override fn Left(unused ref self) -> i32 { return 7; }
  override fn Right(unused ref self) -> i32 { return 8; }
  override fn Extra(unused ref self) -> i32 { return 9; }
}
fn Last(k: Kept*) -> i32 { return k->Extra(); }

inline Cpp '''c++
int Digits(Carbon::Kept& k) {
  Carbon::Middle& m = k;
  Root& root = k;
  int cpp = 100 * m.Left() + 10 * m.Right() + k.Extra();
  int carbon = 10 * Carbon::Both(&m) + Carbon::Last(&k);
  return 1000000 * root.Kind() + 1000 * cpp + carbon;
}
int Inherited() { Carbon::Kept k; return Digits(k); }
int Replaced() { Carbon::Again a; return Digits(a); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Inherited());
  Core.Print(Cpp.Replaced());
  return 0;
}
