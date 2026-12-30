// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -7
//   60000
//   -7
//   60000
//   -14
//   60010
//   -14
//   60010
//
// A negative signed byte and an unsigned short above the signed limit
// must reach the same method through either calling convention.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Result { var a: i32; var b: i32; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, a: i8, b: u16) -> Result {
    return {.a = a as i32, .b = b as i32};
  }
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Result Make(signed char a, unsigned short b) const override {
    Carbon::Result r{};
    r.a = 2 * a;
    r.b = b + 10;
    return r;
  }
};
inline int First(const Carbon::Middle& m) { return m.Make(-7, 60000).a; }
inline int Second(const Carbon::Middle& m) { return m.Make(-7, 60000).b; }
''';

fn Inspect(m: Middle*) {
  Core.Print(Cpp.First(*m));
  Core.Print(Cpp.Second(*m));
  let r: Result = m->Make(-7, 60000);
  Core.Print(r.a);
  Core.Print(r.b);
}

fn Run() {
  var middle: Middle = {.base = Cpp.Root.Root()};
  var leaf: Cpp.Leaf = Cpp.Leaf.Leaf();
  Inspect(&middle);
  Inspect(&leaf);
}
