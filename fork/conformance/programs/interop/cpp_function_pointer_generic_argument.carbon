// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: C++ interop — importing C++ templates, instantiating on Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   -1
//   10
//   1
//
// A generic function and a generic class have a specific for each C++ function
// pointer type. Only one of the types has an `impl` of its own.

import Core library "io";
import Cpp inline '''c++
using Unary = int (*)(int);
using Binary = int (*)(int, int);
inline int Twice(int n) { return 2 * n; }
inline int Add(int a, int b) { return a + b; }
inline Unary GetTwice() { return &Twice; }
inline Binary GetAdd() { return &Add; }
''';

interface Callable { fn Call(self, n: i32) -> i32; }
impl forall [T: type] T as Callable {
  fn Call(unused self, unused n: i32) -> i32 { return -1; }
}
impl Cpp.Unary as Callable {
  fn Call(self, n: i32) -> i32 { return self(n); }
}

fn Invoke[T: Core.Copy](function: T, n: i32) -> i32 {
  return function.(Callable.Call)(n);
}

class Task(T: Core.Copy) {
  var function: T;
  fn Run(self, n: i32) -> i32 { return self.function.(Callable.Call)(n); }
}

fn Run() {
  Core.Print(Invoke(Cpp.GetTwice(), 5));
  Core.Print(Invoke(Cpp.GetAdd(), 5));

  let unary: Task(Cpp.Unary) = {.function = Cpp.GetTwice()};
  let binary: Task(Cpp.Binary) = {.function = Cpp.GetAdd()};
  Core.Print(unary.Run(5));
  Core.Print(binary.Run(5) + 2);
}
