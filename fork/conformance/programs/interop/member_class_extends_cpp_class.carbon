// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the compiler doesn't end if a class in a Carbon class extends a C++ class with a virtual function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// A member class can extend a C++ class, like any other class
// (docs/design/interoperability/README.md, "Accessing C++ classes, structs, and
// members").

import Core library "io";
import Cpp;

inline Cpp '''c++
struct Root {
  virtual ~Root() {}
  virtual int Get() const { return 1; }
};
''';

class Outer {
  base class Inner { extend base: Cpp.Root; }
}

fn Run() -> i32 {
  Core.Print(1);
  return 0;
}
