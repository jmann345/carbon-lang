// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   47
//   45
//   -245
//   -147
//   -47
//   47
//   -45
//   45
//   67
//   65
//   -265
//   -167
//   -67
//   67
//   -65
//   65
//
// The empty trailing pattern takes no runtime argument. Both languages
// supply 7 through Middle even when Leaf overrides Make. The two Carbon
// locals die in reverse order. Each C++ result dies before Print runs.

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
  virtual fn Make(unused self, a: i32, b: i32 = 7, () = ()) -> Ticket {
    return Produce(a * 10 + b);
  }
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Ticket Make(int a, int b) const override {
    return Carbon::Produce(a * 10 + b + 20);
  }
};
inline int Omitted(const Carbon::Middle& m) { return m.Make(4).id; }
inline int Supplied(const Carbon::Middle& m) { return m.Make(4, 5).id; }
''';

fn Consume(m: Middle*) {
  var first: Ticket = m->Make(4);
  var second: Ticket = m->Make(4, 5);
  Core.Print(first.id);
  Core.Print(second.id);
  first.id += 100;
  second.id += 200;
}

fn Inspect(m: Middle*) {
  Consume(m);
  Core.Print(Cpp.Omitted(*m));
  Core.Print(Cpp.Supplied(*m));
}

fn Run() {
  var m: Middle = {.base = Cpp.Root.Root()};
  var x: Cpp.Leaf = Cpp.Leaf.Leaf();
  Inspect(&m);
  Inspect(&x);
}
