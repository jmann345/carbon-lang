// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// C++ code uses a `long double` field of a C++ base class through two Carbon
// classes. Carbon does not support the type, but only C++ names the field.

import Core library "io";
import Cpp inline '''
struct Sample { long double value = 2.5L; };
''';
base class Mid { extend base: Cpp.Sample; }
class Val { extend base: Mid; }
inline Cpp '''
int Use() { Carbon::Val v; return static_cast<int>(v.value * 2); }
''';
fn Run() -> i32 { Core.Print(Cpp.Use()); return 0; }
