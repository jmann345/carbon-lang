// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   9
//   10
//
// Two functions each have a class of the same name with a `+` for C++. C++ can't
// call the second operator of the first class, because it can't complete `Pair`.

import Core library "io";
import Cpp inline '''c++
template <typename T>
int AddFive(const T& t) { return t + 5; }
''';

class Pair { var values: (i32, i32); }

fn First() -> i32 {
  class Local { var v: i32; }
  impl Local as Core.AddWith(i32) where .Result = i32 {
    fn Op(self, n: i32) -> i32 { return self.v + n; }
  }
  impl Local as Core.AddWith(Local) where .Result = Pair {
    fn Op(self, other: Local) -> Pair { return {.values = (self.v, other.v)}; }
  }
  let local: Local = {.v = 10};
  let other: Local = {.v = 9};
  Core.Print(Cpp.AddFive(local));
  return (local + other).values.1;
}

fn Second() -> i32 {
  class Local { var v: i32; }
  impl Local as Core.AddWith(i32) where .Result = i32 {
    fn Op(self, n: i32) -> i32 { return self.v * n; }
  }
  let local: Local = {.v = 2};
  return Cpp.AddFive(local);
}

fn Run() {
  Core.Print(First());
  Core.Print(Second());
}
