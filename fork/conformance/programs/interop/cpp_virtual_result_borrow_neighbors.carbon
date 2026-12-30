// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   6
//   0
//   9
//   8
//   7
//   1
//
// Adapt the results on either side of two borrowed arguments. Reading
// Owner must leave its destruction to the caller. Reading MoveOnly must
// require neither a copy nor a move.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
inline int drops = 0;
inline void Drop() { ++drops; }
inline int Drops() { return drops; }
struct MoveOnly {
  int n;
  explicit MoveOnly(int x) : n(x) {}
  MoveOnly(MoveOnly&& x) : n(x.n) { x.n = -1; }
  ~MoveOnly() {}
};
''';

class Owner {
  var n: i32;
  impl as Core.DestroyImpl { fn Op(unused ref self) { Cpp.Drop(); } }
}

class Result { var id: i32; var pad: i64; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn First(unused self, n: i32) -> Result {
    return {.id = n + 1, .pad = 0};
  }
  virtual fn Read(unused self, x: Owner) -> i32 { return x.n; }
  virtual fn Look(unused self, x: Cpp.MoveOnly) -> i32 { return x.n; }
  virtual fn Last(unused self, n: i32) -> Result {
    return {.id = n + 2, .pad = 0};
  }
}

class Child {
  extend base: Middle;
  override fn Read(unused self, x: Owner) -> i32 { return x.n + 1; }
  override fn Look(unused self, x: Cpp.MoveOnly) -> i32 { return x.n + 1; }
}

fn Inspect(m: Middle*) {
  var owner: Owner = {.n = 5};
  var item: Cpp.MoveOnly = Cpp.MoveOnly.MoveOnly(8);
  Core.Print(m->First(5).id);
  Core.Print(m->Read(owner));
  Core.Print(Cpp.Drops());
  Core.Print(m->Look(item));
  Core.Print(item.n);
  Core.Print(m->Last(5).id);
}

fn Run() {
  var d: Child = {.base = {.base = Cpp.Root.Root()}};
  Inspect(&d);
  Core.Print(Cpp.Drops());
}
