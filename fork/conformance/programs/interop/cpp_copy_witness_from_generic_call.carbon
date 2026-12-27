// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   12
//
// A generic function that copies a value of a C++ class calls the class's
// copy constructor through its `Core.Copy` witness, whether the call comes
// from another generic function or from a concrete one
// (docs/design/classes.md, "Operations performed field-wise"). `X` adds 1 in
// its copy constructor, and `CopyIt` copies twice.

import Core library "io";
import Cpp;

inline Cpp '''c++
struct X {
  int v;
  X(int k) : v(k) {}
  X(const X& o) : v(o.v + 1) {}
  ~X() {}
};
''';

fn CopyIt[U: Core.Copy & Core.Destroy](u: U) -> U {
  var w: U = u;
  return w;
}

fn FromGeneric[T: Core.Copy & Core.Destroy](unused x: T, c: Cpp.X) -> i32 {
  return CopyIt(c).v;
}

fn FromConcrete(c: Cpp.X) -> i32 {
  return CopyIt(c).v;
}

fn Run() -> i32 {
  let x: Cpp.X = Cpp.X.X(10);
  Core.Print(FromGeneric(true, x));
  Core.Print(FromConcrete(x));
  return 0;
}
