// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   1
//
// Two generic bases inherit a C++ virtual destructor. The leaf only
// overrides a C++ method. No Carbon virtual slot is introduced. C++ destroys
// the leaf through its root, which runs the destructor of the root once.

import Core library "io";
import Cpp inline '''c++
#include <new>

inline int destroyed = 0;
struct Root {
  virtual int Id() { return 1; }
  virtual ~Root() { ++destroyed; }
};
inline int Read(Root& x) { return x.Id(); }
inline int Destroy(Root& x) {
  destroyed = 0;
  x.~Root();
  int result = destroyed;
  // The caller owns the object and destroys it again.
  new (&x) Root;
  return result;
}
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
}

base class Relay(T: type) {
  extend base: Layer(T);
}

class Leaf {
  extend base: Relay(i32);
  override fn Id(unused ref self) -> i32 { return 7; }
}

fn Run() {
  var leaf: Leaf = {.base = {.base = {.base = Cpp.Root.Root()}}};
  Core.Print(Cpp.Read(ref leaf));
  Core.Print(Cpp.Destroy(ref leaf));
}
