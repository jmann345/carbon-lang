// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   8
//   9
//   8
//
// A Carbon value parameter borrows a move-only C++ object. Neither the
// base implementation nor its override may copy or consume it.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
struct MoveOnly {
  int v;
  MoveOnly(int x) : v(x) {}
  MoveOnly(MoveOnly&& o) : v(o.v) { o.v = -1; }
  ~MoveOnly() {}
};
''';

base class Mid {
  extend base: Cpp.Root;
  virtual fn Look(unused self, o: Cpp.MoveOnly) -> i32 { return o.v; }
}
class D {
  extend base: Mid;
  override fn Look(unused self, o: Cpp.MoveOnly) -> i32 { return o.v + 1; }
}

fn Do(p: Mid*) {
  var m: Cpp.MoveOnly = Cpp.MoveOnly.MoveOnly(8);
  Core.Print(p->Look(m));
  Core.Print(m.v);
}

fn Run() {
  var m: Mid = {.base = Cpp.Root.Root()};
  Do(&m);
  var d: D = {.base = {.base = Cpp.Root.Root()}};
  Do(&d);
}
