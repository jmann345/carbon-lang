// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   42
//   17
//
// The class has an in-place initializer, but the layout depends on T.
// Destroying the newly initialized destination would overwrite its tag.

import Core library "io";
import Cpp inline '''c++
struct Payload {
  int n;
  explicit Payload(int n) : n(n) {}
  Payload(const Payload&) = default;
  ~Payload() {}
};
''';

class Packet(T: Core.Copy & Core.Destroy) {
  var value: T;
  var tag: i32;
  impl as Core.DestroyImpl {
    fn Op(ref self) { self.tag = -1; }
  }
}

fn Replace[T: Core.Copy & Core.Destroy](ref p: Packet(T), src: T) {
  p = {.value = src, .tag = 42};
}

fn Run() -> i32 {
  var p: Packet(Cpp.Payload) = {.value = Cpp.Payload.Payload(4), .tag = 3};
  var src: Cpp.Payload = Cpp.Payload.Payload(17);
  Replace(ref p, src);
  Core.Print(p.tag);
  Core.Print(p.value.n);
  return 0;
}
