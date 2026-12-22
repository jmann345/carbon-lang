// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — C++20 concepts <-> named predicates mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
// SKIP: known-missing slice — C++ code cannot yet call a Carbon interface's members: since PR 178 (F-042) the `requires Carbon::HasGet<T>` clause is satisfied under `-std=c++20`, but `t.Get()` then fails with: error: no member named 'Get' in 'Carbon::Main::Val' (pinned by `fail_todo_call_method` in toolchain/check/testdata/interop/cpp/template/concept_export.carbon).
//
// The missing slice of this PARTIAL bullet: C++ code that both constrains on a
// Carbon interface and calls its member. The constraint part works since
// PR 178 (`interop/cpp_concept_export_satisfied.carbon`): UseGet's `requires
// Carbon::HasGet<T>` is satisfied by `impl Val as HasGet`. The call `t.Get()`
// needs the interface's methods exported as members of the C++ class, after
// which this program should return 5.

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
