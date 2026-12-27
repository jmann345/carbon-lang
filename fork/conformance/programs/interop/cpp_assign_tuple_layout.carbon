// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   17
//   12
//   23
//
// The tuple has a known arity but its second element's layout is unknown
// when Replace is checked. Its first element must survive each assignment.

import Core library "io";
import Cpp inline '''c++
struct Payload {
  int n;
  explicit Payload(int n) : n(n) {}
  Payload(const Payload&) = default;
  ~Payload() {}
};
''';

class Tag {
  var n: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { self.n = -1; }
  }
}

alias Small = (Tag, i32);
alias Large = (Tag, Cpp.Payload);

fn Replace[T: Core.Copy & Core.Destroy](ref dst: (Tag, T), value: T) {
  dst = ({.n = 12}, value);
}

fn Run() -> i32 {
  var a: Small = ({.n = 1}, 4);
  var b: Large = ({.n = 2}, Cpp.Payload.Payload(8));
  var source: Cpp.Payload = Cpp.Payload.Payload(23);
  Replace(ref a, 17 as i32);
  Core.Print(a.0.n);
  Core.Print(a.1);
  Replace(ref b, source);
  Core.Print(b.0.n);
  Core.Print(b.1.n);
  return 0;
}
