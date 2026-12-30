// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   48
//   -148
//
// C++ only reads a field. The virtual method takes one pair in Carbon
// even though its two elements become separate runtime parameters.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

base class Middle {
  extend base: Cpp.Root;
  var n: i32;
  virtual fn Make(self, (a: i32, b: i32)) -> Ticket {
    return {.id = self.n + a * 10 + b};
  }
}

inline Cpp '''c++
inline int Read(const Carbon::Middle& m) { return m.n; }
''';

fn Inspect(m: Middle*) {
  Core.Print(Cpp.Read(*m));
  var t: Ticket = m->Make((4, 5));
  Core.Print(t.id);
  t.id += 100;
}

fn Run() {
  var m: Middle = {.base = Cpp.Root.Root(), .n = 3};
  Inspect(&m);
}
