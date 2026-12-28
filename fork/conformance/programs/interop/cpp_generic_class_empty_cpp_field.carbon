// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes when it lays out a generic class with a virtual function and a field of an empty C++ class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2

import Core library "io";
import Cpp inline '''c++
struct Root { virtual int Id() { return 1; } };
struct Empty {};
inline int Read(Root& x) { return x.Id(); }
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var kid: T;
}

class Leaf {
  extend base: Layer(Cpp.Empty);
  override fn Id(ref self) -> i32 { return 2; }
}

fn Run() {
  var leaf: Leaf =
      {.base = {.base = Cpp.Root.Root(), .kid = Cpp.Empty.Empty()}};
  Core.Print(Cpp.Read(ref leaf));
}
