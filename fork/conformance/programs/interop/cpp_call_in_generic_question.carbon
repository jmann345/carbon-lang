// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   5
//   -1
//
// A checked generic calls a C++ template with an argument of its own type
// parameter. The call is resolved when the generic is called with a type, and
// so is a `?` whose operand holds it.

import Core library "io";
import Cpp inline '''c++
template <typename T>
inline int ToInt(T x) { return static_cast<int>(x); }
''';

fn Find(id: i32) -> Core.Optional(i32) {
  if (id > 3) { return Core.Optional(i32).Some(id); }
  return Core.Optional(i32).None();
}

fn F[T: Core.Copy & Core.Destroy](x: T) -> Core.Optional(i32) {
  Core.Print(Find(Cpp.ToInt(x))?);
  return Core.Optional(i32).Some(5);
}

fn Print(x: Core.Optional(i32)) {
  if (x.HasValue()) { Core.Print(x.Get()); } else { Core.Print(-1); }
}

fn Run() -> i32 {
  Print(F(7 as i32));
  Print(F(1 as i32));
  return 0;
}
