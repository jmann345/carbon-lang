// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Virtual dispatch
// KNOWN-FAIL: RUN-FAIL an adapter of a generic class gets no vtable pointer when it is completed, if a file that the class can use has C++ code
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//
// The object is complete after the conversion from `partial Adapter`
// (docs/design/classes.md, "Partial class type").

import Core library "io";
import Cpp inline '''c++
inline int Twice(int n) { return n * 2; }
''';

base class Shape(T: Core.Destroy) {
  var n: i32;
  virtual fn Get(self) -> i32 { return Cpp.Twice(self.n); }
  fn Make(n: i32) -> partial Self { return {.n = n}; }
}

base class Adapter {
  adapt Shape(i32);
  fn Make(n: i32) -> partial Self {
    return Shape(i32).Make(n) as (partial Self);
  }
}

fn Run() {
  var adapter: Adapter = Adapter.Make(3);
  Core.Print((adapter as Shape(i32)).Get());
}
