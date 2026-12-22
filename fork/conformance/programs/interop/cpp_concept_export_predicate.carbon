// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
// COMPILE-ARGS: --clang-arg=-std=c++20
// KNOWN-FAIL: COMPILE-FAIL a C++ template that a Carbon interface constrains cannot call the interface's method on a Carbon class
//
// The missing slice of this PARTIAL bullet: C++ code that both constrains on a
// Carbon interface and calls its member. The constraint part works
// (`interop/cpp_concept_export_satisfied.carbon`). The call needs the
// interface's methods as members of the exported C++ class.

import Core library "io";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

class Val {
  var v: i32;
}
impl Val as HasGet {
  fn Get(self: Self) -> i32 { return self.v; }
}

inline Cpp '''
template<typename T> requires Carbon::HasGet<T>
int UseGet(T t) { return t.Get(); }
''';

fn Run() -> i32 {
  var x: Val = {.v = 5};
  Core.Print(Cpp.UseGet(x));
  return 0;
}
