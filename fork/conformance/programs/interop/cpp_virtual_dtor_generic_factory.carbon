// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// Carbon initializes a generic class over a polymorphic C++ base and
// reads its own field. No C++ expression needs to inspect the object.

import Core library "io";
import Cpp inline '''c++
struct Root {
  virtual ~Root() {}
};
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var n: T;
}

fn Make() -> Layer(i32) { return {.base = Cpp.Root.Root(), .n = 7}; }

fn ReadField() -> i32 {
  var x: Layer(i32) = Make();
  return x.n;
}

fn Run() { Core.Print(ReadField()); }
