// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   59
//   59
//   68
//   68
//
// Supply both boolean values to each virtual implementation. The first
// call of each pair comes from C++ and the second from Carbon.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Result { var id: i32; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Pick(unused self, flag: bool) -> Result {
    if (flag) { return {.id = 9}; }
    return {.id = 5};
  }
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Result Pick(bool flag) const override {
    Carbon::Result r{};
    r.id = flag ? 8 : 6;
    return r;
  }
};
inline int Visible(const Carbon::Middle& m) {
  return 10 * m.Pick(false).id + m.Pick(true).id;
}
''';

fn Inspect(m: Middle*) {
  Core.Print(Cpp.Visible(*m));
  let a: Result = m->Pick(false);
  let b: Result = m->Pick(true);
  Core.Print(a.id * 10 + b.id);
}

fn Run() {
  var middle: Middle = {.base = Cpp.Root.Root()};
  var leaf: Cpp.Leaf = Cpp.Leaf.Leaf();
  Inspect(&middle);
  Inspect(&leaf);
}
