// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   5
//
// A default value can need a conversion that a C++ constructor makes at run
// time. The function can be exported to C++, and implement an interface.

import Core library "io";
import Cpp;

inline Cpp '''
struct Text {
  Text(int size) : size(size) {}
  int size;
};
''';

class Sum {
  var n: i32;
  fn Of(a: i32, b: Cpp.Text = 5) -> i32 { return a + b.size; }
}

interface Add {
  fn Call(ref self, b: Cpp.Text) -> i32;
}
impl Sum as Add {
  fn Call(ref self, b: Cpp.Text = 5) -> ref i32 {
    self.n += b.size;
    return self.n;
  }
}

fn CallAdd[T: Add](ref x: T) -> i32 { return x.(Add.Call)(4 as i32); }

inline Cpp '''
inline int FromCpp() { return Carbon::Sum::Of(1, Text(3)); }
''';

fn Run() {
  Core.Print(Cpp.FromCpp());
  var sum: Sum = {.n = 1};
  Core.Print(CallAdd(ref sum));
}
