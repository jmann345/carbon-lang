// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH C++ destruction through the root skips the `Core.DestroyImpl` of a generic base
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// The virtual form of cpp_destroys_generic_base: the destructor of `Layer(i32)`
// runs when C++ destroys an object of a derived class through its root.

import Core library "io";
import Cpp inline '''c++
struct Root {
  virtual int Id() { return 1; }
  virtual ~Root() {}
};
[[gnu::noinline]] inline void Destroy(Root& x) { x.~Root(); }
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var destroyed: i32*;
  impl as Core.DestroyImpl {
    fn Op(ref self) { ++*self.destroyed; }
  }
}

class Leaf {
  extend base: Layer(i32);
  override fn Id(unused ref self) -> i32 { return 7; }
}

fn Run() {
  var destroyed: i32 = 0;
  var leaf: Core.MaybeUnformed(Leaf);
  leaf unsafe as Leaf =
      {.base = {.base = Cpp.Root.Root(), .destroyed = &destroyed}};
  Cpp.Destroy(ref leaf unsafe as Leaf);
  Core.Print(destroyed);
}
