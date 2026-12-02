// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — open overload sets as extension points (swap etc.)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   1
//
// Carbon checked generic code constrained by `Core.Swap` swaps two values of a
// C++ type through a synthesized witness backed by the type's ADL `swap`
// overload.

import Core library "io";
import Cpp inline '''c++
namespace ext {
struct Box {
  int n;
  static auto Make(int v) -> Box { return Box{v}; }
};
inline auto swap(Box& a, Box& b) -> void {
  int t = a.n;
  a.n = b.n;
  b.n = t;
}
}  // namespace ext
''';

fn SwapThroughExtensionPoint[T: Core.Swap](a: T*, b: T*) {
  (*a).(Core.Swap.Op)(ref (*b));
}

fn Run() -> i32 {
  var a: Cpp.ext.Box = Cpp.ext.Box.Make(1);
  var b: Cpp.ext.Box = Cpp.ext.Box.Make(2);
  SwapThroughExtensionPoint(&a, &b);
  Core.Print(a.n);
  Core.Print(b.n);
  return 0;
}
