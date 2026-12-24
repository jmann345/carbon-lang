// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL an abstract class can't extend a C++ class with a virtual destructor, because the toolchain asks whether an object of it can be destroyed
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// An abstract class can extend a C++ class
// (docs/design/interoperability/README.md, "Accessing C++ classes, structs, and
// members"). No object of it is made here.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Root {
  virtual ~Root() {}
  virtual int Get() const { return 1; }
};
''';

abstract class Shape {
  extend base: Cpp.Root;
  abstract fn Area(self) -> i32;
}

fn Run() -> i32 {
  Core.Print(1);
  return 0;
}
