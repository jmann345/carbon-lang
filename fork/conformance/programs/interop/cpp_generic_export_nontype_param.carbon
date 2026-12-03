// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — exporting Carbon templates/checked generics as C++ templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// Exports a Carbon generic function with a non-type integer parameter as a C++
// function template with a non-type template parameter and calls it from C++.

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
