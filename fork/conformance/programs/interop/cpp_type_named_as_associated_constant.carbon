// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// An associated constant of an interface that a Carbon class extends is no
// member in C++. It does not hide the C++ struct of the same name in a C++ class
// that derives from the Carbon class.

import Core library "io";
import Cpp;

base class Base {
  var b: i32;
}

base class Val {
  extend base: Base;
  extend impl as Core.Negate where .Result = i32 {
    fn Op(self: Self) -> i32 { return -self.b; }
  }
}

inline Cpp '''
struct Result { int code; };
struct D : Carbon::Val {
  Result Check() const { return {3}; }
};
int Use() { D d; return d.Check().code; }
''';

fn Run() -> i32 {
  Core.Print(Cpp.Use());
  return 0;
}
