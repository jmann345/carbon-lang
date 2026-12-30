// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   1
//   0
//
// Read borrows its owner. A Carbon override can read the resource while
// it remains live until the end of Do. Count releases even after an error.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
inline int live = 0;
inline int* _Nonnull Acquire() { ++live; return new int(5); }
inline void Release(int* _Nonnull p) { --live; if (live >= 0) delete p; }
inline int Live() { return live; }
''';

class Owner {
  var p: i32*;
  impl as Core.DestroyImpl { fn Op(ref self) { Cpp.Release(self.p); } }
}
fn MakeOwner() -> Owner { return {.p = Cpp.Acquire()}; }

base class Mid {
  extend base: Cpp.Root;
  virtual fn Read(unused self, o: Owner) -> i32 { return *o.p; }
}
class D {
  extend base: Mid;
  override fn Read(unused self, o: Owner) -> i32 { return *o.p + 1; }
}

fn Do(p: Mid*) {
  var o: Owner = MakeOwner();
  Core.Print(p->Read(o));
  Core.Print(Cpp.Live());
}

fn Run() {
  var d: D = {.base = {.base = Cpp.Root.Root()}};
  Do(&d);
  Core.Print(Cpp.Live());
}
