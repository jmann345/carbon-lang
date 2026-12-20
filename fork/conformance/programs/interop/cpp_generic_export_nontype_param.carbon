// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// Known-missing slice of the bullet, written ahead of the feature per
// process.md step 1. Shape from check/testdata/interop/cpp/function/export/
// generic.carbon (fail_todo_non_type_generic: `fn F[unused N: i32]()` +
// `Carbon::F<3>()`), made runtime-observable for when it lands.

import Core library "io";
import Cpp;

fn Constant[N: i32]() -> i32 {
  return N;
}

inline Cpp '''
auto UseConstant() -> int {
  return Carbon::Constant<3>();
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.UseConstant());
  return 0;
}
