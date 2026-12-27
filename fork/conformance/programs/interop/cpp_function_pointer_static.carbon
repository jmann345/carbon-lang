// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   71
//   1
//
// A function declared in a class with no self parameter has an ordinary
// function pointer type. C++ takes and returns its Carbon class by value.

import Core library "io";
import Cpp;

class Pair { var a: i32; var b: i32; }

fn Make() -> Pair { return {.a = 1, .b = 7}; }

class Worker {
  fn Flip(p: Pair) -> Pair { return {.a = p.b, .b = p.a}; }
}

inline Cpp '''c++
using Op = Carbon::Pair (*)(Carbon::Pair);
inline int Apply(Op op) {
  auto p = op(Carbon::Make());
  return p.a * 10 + p.b;
}
inline int Same(Op op) { return op == &Carbon::Worker::Flip; }
''';

fn Run() {
  Core.Print(Cpp.Apply(Worker.Flip));
  Core.Print(Cpp.Same(Worker.Flip));
}
