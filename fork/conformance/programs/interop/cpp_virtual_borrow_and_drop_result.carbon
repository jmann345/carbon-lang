// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   5
//   -6
//   -5
//   7
//   5
//   -7
//   -5
//
// A Carbon value parameter borrows its argument. The result and source
// are distinct objects. Each destructor prints its object's negated id,
// once, at the end of Observe in reverse order of construction.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Owner {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

class Ticket {
  var id: i32;
  impl as Core.DestroyImpl { fn Op(ref self) { Core.Print(-self.id); } }
}

base class Mid {
  extend base: Cpp.Root;
  virtual fn Make(unused self, v: Owner) -> Ticket {
    return {.id = v.id + 1};
  }
}

class Derived {
  extend base: Mid;
  override fn Make(unused self, v: Owner) -> Ticket {
    return {.id = v.id + 2};
  }
}

fn Observe(p: Mid*) {
  var source: Owner = {.id = 5};
  var result: Ticket = p->Make(source);
  Core.Print(result.id);
  Core.Print(source.id);
}

fn Run() {
  var m: Mid = {.base = Cpp.Root.Root()};
  var d: Derived = {.base = {.base = Cpp.Root.Root()}};
  Observe(&m);
  Observe(&d);
}
