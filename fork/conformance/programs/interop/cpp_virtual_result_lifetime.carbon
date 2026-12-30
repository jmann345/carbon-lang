// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   -106
//   -6
//   6
//   15
//   -115
//   -15
//   15
//
// Carbon owns one result until the end of Consume. In the C++ call the
// temporary dies after its id is read, before Print runs.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

fn Produce(n: i32) -> Ticket { return {.id = n}; }

base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, n: i32) -> Ticket { return Produce(n + 1); }
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Ticket Make(int n) const override { return Carbon::Produce(n + 10); }
};
inline int ThroughCpp(const Carbon::Middle& m) { return m.Make(5).id; }
''';

fn Consume(m: Middle*) {
  var t: Ticket = m->Make(5);
  Core.Print(t.id);
  t.id += 100;
}

fn Inspect(m: Middle*) {
  Consume(m);
  Core.Print(Cpp.ThroughCpp(*m));
}

fn Run() {
  var m: Middle = {.base = Cpp.Root.Root()};
  var x: Cpp.Leaf = Cpp.Leaf.Leaf();
  Inspect(&m);
  Inspect(&x);
}
