// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL a Carbon class cannot extend a C++ class whose destructor is protected
// EXPECT-EXIT: 2
//
// A C++ class with a protected destructor is a base class and nothing else. A
// Carbon class can extend it, because the code of a class can call the
// protected members of its base (docs/design/classes.md, "Protected access").

import Cpp;

inline Cpp '''c++
struct Counted {
  int* _Nonnull destroyed;
  explicit Counted(int* _Nonnull destroyed) : destroyed(destroyed) {}
 protected:
  ~Counted() { *destroyed += 2; }
};
''';

class Item { extend base: Cpp.Counted; }

fn MakeAndDestroy(destroyed: i32*) {
  var unused item: Item = {.base = Cpp.Counted.Counted(destroyed)};
}

fn Run() -> i32 {
  var destroyed: i32 = 0;
  MakeAndDestroy(&destroyed);
  return destroyed;
}
