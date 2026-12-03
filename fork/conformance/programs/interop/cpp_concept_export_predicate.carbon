// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// Exports a Carbon interface (`HasGet`) as a C++20 concept used in a `requires`
// clause of C++ code consuming Carbon types: `UseGet`'s
// `requires Carbon::HasGet<T>` is satisfied by `impl Val as HasGet` and returns
// 5.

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
