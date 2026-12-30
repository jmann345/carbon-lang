// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   16
//   17
//   7
//   -7
//   7
//   17
//   19
//   9
//   -9
//
// Both arguments point at the same live owner. Write through the first and
// read through the second. Only Inspect destroys the owner, after both calls.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Owner {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

class Result { var n: i32; var pad: i64; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Touch(unused ref self, a: Owner*, b: Owner*) -> Result {
    a->id += 1;
    return {.n = b->id + 10, .pad = 0};
  }
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Result Touch(Carbon::Owner* a, Carbon::Owner* b) & override {
    Carbon::Result r{};
    if (a == b) {
      a->id += 2;
      r.n = b->id + 10;
    }
    return r;
  }
};
inline int ThroughCpp(Carbon::Middle* _Nonnull m, Carbon::Owner* _Nonnull p) {
  return m->Touch(p, p).n;
}
''';

fn Inspect(m: Middle*) {
  var owner: Owner = {.id = 5};
  var answer: Result = m->Touch(&owner, &owner);
  Core.Print(owner.id);
  // A displaced argument can leave the output storage unwritten.
  if (owner.id != 5) {
    Core.Print(answer.n);
  }
  Core.Print(Cpp.ThroughCpp(m, &owner));
  Core.Print(owner.id);
}

fn Run() {
  var m: Middle = {.base = Cpp.Root.Root()};
  var x: Cpp.Leaf = Cpp.Leaf.Leaf();
  Inspect(&m);
  Inspect(&x);
}
