// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   17
//   17
//   28
//   28
//
// A three-word result uses return storage in both conventions on Linux
// x86-64. Keep its fields and the mixed scalar parameters distinct.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Wide { var first: i64; var x: f64; var last: i64; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, x: f64, flag: bool, n: i32) -> Wide {
    if (flag) { return {.first = 1, .x = x, .last = n as i64}; }
    return {.first = 0, .x = x, .last = 0};
  }
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Wide Make(double x, bool flag, int n) const override {
    Carbon::Wide w{};
    w.first = flag ? 2 : 0;
    w.x = x;
    w.last = n + 1;
    return w;
  }
};
inline int Code(const Carbon::Wide& w) {
  if (w.x != 3.5) return -1;
  if (w.first == 1 && w.last == 7) return 17;
  if (w.first == 2 && w.last == 8) return 28;
  return -2;
}
inline int Visible(const Carbon::Middle& m) {
  return Code(m.Make(3.5, true, 7));
}
''';

fn Inspect(m: Middle*) {
  Core.Print(Cpp.Visible(*m));
  let w: Wide = m->Make(3.5, true, 7);
  Core.Print(Cpp.Code(w));
}

fn Run() {
  var middle: Middle = {.base = Cpp.Root.Root()};
  var leaf: Cpp.Leaf = Cpp.Leaf.Leaf();
  Inspect(&middle);
  Inspect(&leaf);
}
