// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// The missing slice of this PARTIAL bullet: a Carbon interface (the named
// predicate) used as a C++20 concept in a `requires` clause of C++ code that
// consumes Carbon types. Carbon classes and their members DO export
// (Carbon::Tally in cpp_type_export_carbon_class.carbon, same mid-file
// `inline Cpp '''...'''` form from check/testdata/interop/cpp/class/export/),
// so the constrained function call below is the first thing that should
// start passing once interface export lands: UseGet's `requires
// Carbon::HasGet<T>` would be satisfied by `impl Val as HasGet` and return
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
