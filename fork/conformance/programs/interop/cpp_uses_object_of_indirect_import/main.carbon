// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   515
//   5
//
// This file only imports `top`, and `top` only `mid`. C++ reads and changes an object
// of a generic class in `deep`, through fields and methods. It is the same object all
// the time.

import Core library "io";
import Cpp;
import library "top";

inline Cpp '''c++
int Use(Carbon::Top* top) {
  int before = top->mid.deep.Get();
  top->mid.Ref()->Set(before + 1);
  auto& deep = top->mid.deep;
  return deep.Get() * 100 + deep.inner.Triple();
}
''';

fn Run() {
  var top: Top = Make(4);
  Core.Print(Cpp.Use(&top));
  Core.Print(top.mid.deep.Get());
}
