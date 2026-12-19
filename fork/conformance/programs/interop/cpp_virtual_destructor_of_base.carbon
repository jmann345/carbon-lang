// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// A Carbon class whose C++ base has a virtual destructor is built and
// destroyed. Destroying the C++ base subobject calls its destructor directly,
// not through the vtable, which holds the Carbon class's destructor.

import Core library "io";
import Cpp;

inline Cpp '''
struct OnlyDtor {
  virtual ~OnlyDtor() {}
};
''';

class A {
  extend base: Cpp.OnlyDtor;
}

fn Run() -> i32 {
  var a: A = {.base = Cpp.OnlyDtor.OnlyDtor()};
  Core.Print(1);
  return 0;
}
