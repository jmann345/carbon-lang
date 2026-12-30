// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//
// C++ templates that nothing uses name functions with default values. Nothing
// else in this file uses the types of these values.

import Core library "io";
import library "lib";
import Cpp;

inline Cpp '''c++
template <class T> int CallAll(T t) {
  return Carbon::TakeInt(t) + Carbon::TakePair(t) + Carbon::TakeCopied(t) +
         Carbon::TakeArray(t) + Carbon::TakeChoice(t);
}
template <class T> using Result = decltype(Carbon::TakeInDecltype(T()));
inline int Three() { return 3; }
''';

fn Run() {
  Core.Print(Cpp.Three());
}
