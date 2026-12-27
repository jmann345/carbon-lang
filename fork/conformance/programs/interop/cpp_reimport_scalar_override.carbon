// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   33
//   44
//
// Carbon imports Leaf as a base. Kept inherits the C++ override of the
// Carbon method, and Again replaces it. Each line gives the C++ and
// Carbon calls through Middle, with no class argument or result.

import Core library "io";
import Cpp inline '''c++
struct Root {
  virtual int Kind() { return 1; }
  virtual ~Root() {}
};
''';

base class Middle {
  extend base: Cpp.Root;
  virtual fn Value(unused self) -> i32 { return 2; }
}
fn Read(m: Middle*) -> i32 { return m->Value(); }

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  int Value() const override { return 3; }
};
''';

base class Kept { extend base: Cpp.Leaf; }
base class Again {
  extend base: Kept;
  override fn Value(unused self) -> i32 { return 4; }
}

inline Cpp '''c++
int Both(Carbon::Middle& m) {
  return 10 * m.Value() + Carbon::Read(&m);
}
int Inherited() { Carbon::Kept k; return Both(k); }
int Replaced() { Carbon::Again a; return Both(a); }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Inherited());
  Core.Print(Cpp.Replaced());
  return 0;
}
