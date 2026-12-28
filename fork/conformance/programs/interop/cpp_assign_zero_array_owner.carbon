// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   -12
//   21
//   -21
//
// No Resource lives in an empty array. Assignment evaluates both reads
// before destroying the old owner and moving in the new one
// (docs/design/assignment.md).

import Core library "io";
import Cpp inline '''c++
struct Resource {
  int n;
  ~Resource() {}
};
''';

class Owner(T: type) {
  var a: i32;
  var values: array(Cpp.Resource, 0);
  var b: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { Core.Print(-(10 * self.a + self.b)); }
  }
}

fn Exchange[T: type](ref p: Owner(T)) {
  p = {.a = p.b, .values = (), .b = p.a};
}

fn Run() -> i32 {
  var p: Owner(i32) = {.a = 1, .values = (), .b = 2};
  Exchange(ref p);
  Core.Print(10 * p.a + p.b);
  return 0;
}
