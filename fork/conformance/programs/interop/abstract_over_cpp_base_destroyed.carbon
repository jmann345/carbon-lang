// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL an object of a class whose abstract base extends a C++ class can't be destroyed: `partial` of the C++ class doesn't implement `Core.Destroy`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A class that extends an abstract Carbon class, which extends a C++ class, can
// be the type of a `var` (docs/design/values.md, "Core.SubobjectDestroy"; the
// C++ base is destroyed by its destructor).

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Base {
  ~Base() {}
  int id = 0;
};
''';

abstract class Middle {
  extend base: Cpp.Base;
  abstract fn F(self) -> i32;
}

class Leaf {
  extend base: Middle;
  override fn F(unused self) -> i32 { return 7; }
}

fn Run() -> i32 {
  var leaf: Leaf = {.base = {.base = Cpp.Base.Base()}};
  Core.Print(leaf.F());
  return 0;
}
