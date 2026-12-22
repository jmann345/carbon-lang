// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
// SKIP: known-missing slice — this program waits on two things. It has no `COMPILE-ARGS: --clang-arg=-std=c++20`, so it compiles as C++17, where `Carbon::HasGet` still gives: error: semantics TODO: `interop with unsupported type` and: error: no member named 'HasGet' in namespace 'Carbon' (pinned by toolchain/check/testdata/interop/cpp/template/concept_export_cpp17.carbon). Under C++20, since PR 178 (F-042), the `requires Carbon::HasGet<T>` clause is satisfied, but `t.Get()` then fails with: error: no member named 'Get' in 'Carbon::Main::Val' (pinned by `fail_todo_call_method` in toolchain/check/testdata/interop/cpp/template/concept_export.carbon).
//
// The missing slice of this PARTIAL bullet: C++ code that both constrains on a
// Carbon interface and calls its member. The constraint part works under
// C++20 since PR 178 (`interop/cpp_concept_export_satisfied.carbon`). This
// program can return 5 once it is compiled as C++20 and the interface's
// methods are exported as members of the C++ class.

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
