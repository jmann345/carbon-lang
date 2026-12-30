// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   11
//   22
//   22
//
// Both floating-point widths are inputs. Compare the visible C++ call
// with the Carbon call through the same base for each implementation.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Sample { var x: f32; var y: f64; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, x: f32, y: f64) -> Sample {
    return {.x = x, .y = y};
  }
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Sample Make(float x, double y) const override {
    Carbon::Sample s{};
    s.x = -x;
    s.y = -y;
    return s;
  }
};
inline int Code(const Carbon::Sample& s) {
  if (s.x == 1.5f && s.y == 4.25) return 11;
  if (s.x == -1.5f && s.y == -4.25) return 22;
  return -1;
}
inline int Visible(const Carbon::Middle& m) {
  return Code(m.Make(1.5f, 4.25));
}
''';

fn Inspect(m: Middle*) {
  Core.Print(Cpp.Visible(*m));
  let s: Sample = m->Make(1.5 as f32, 4.25);
  Core.Print(Cpp.Code(s));
}

fn Run() {
  var middle: Middle = {.base = Cpp.Root.Root()};
  var leaf: Cpp.Leaf = Cpp.Leaf.Leaf();
  Inspect(&middle);
  Inspect(&leaf);
}
