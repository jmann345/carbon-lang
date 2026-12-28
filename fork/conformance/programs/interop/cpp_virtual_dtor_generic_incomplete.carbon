// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the destructor of a generic class is defined although C++ only refers to the class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//
// Destroying `Handle` needs the complete `Impl`. Nothing destroys or creates a
// `Layer(Cpp.Handle)` here, so Clang and GCC accept the same class template.

import Core library "io";
import Cpp inline '''c++
#include <memory>
struct Root {
  virtual int Id() { return 1; }
  virtual ~Root() {}
};
struct Impl;
using Handle = std::unique_ptr<Impl>;
inline int Read(Root& x) { return x.Id(); }
''';

base class Layer(T: type) {
  extend base: Cpp.Root;
  var field: T;
}

fn G(ref x: Layer(Cpp.Handle)) -> i32 { return Cpp.Read(ref x); }

fn Run() { Core.Print(1); }
