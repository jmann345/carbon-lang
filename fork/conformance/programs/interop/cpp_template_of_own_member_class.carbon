// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// KNOWN-FAIL: COMPILE-FAIL the compiler recurses without end if a class has a field whose type is a C++ template of its own member class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//
// A member class is complete after its closing brace, so a field of the class
// around it can have a type that needs the complete member class.

import Core library "io";
import Cpp;

inline Cpp '''c++
template <typename T> struct Box {
  explicit Box(T t) : t(t) {}
  T Get() const { return t; }
  T t;
};
''';

class Outer {
  class Inner { var i: i32; }
  var box: Cpp.Box(Inner);
}

fn Run() -> i32 {
  let inner: Outer.Inner = {.i = 7};
  var outer: Outer = {.box = Cpp.Box(Outer.Inner).Box(inner)};
  Core.Print(outer.box.Get().i);
  return 0;
}
