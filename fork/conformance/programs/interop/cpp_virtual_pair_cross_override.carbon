// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//   607
//   1507
//
// A C++ root supplies two destructor slots. Carbon introduces two methods
// with different argument and result conventions. The C++ leaf overrides
// only the first, and the second still calls the original Carbon body.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Payload { var id: i32; var padding: i64; }
base class Middle {
  extend base: Cpp.Root;
  virtual fn Make(unused self, n: i32) -> Payload {
    return {.id = n + 1, .padding = 0};
  }
  virtual fn Read(unused self, value: Payload) -> i32 { return value.id; }
}

fn CallMake(x: Middle*) -> i32 { return x->Make(5).id; }
fn CallRead(x: Middle*) -> i32 {
  return x->Read({.id = 7, .padding = 0});
}

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Payload Make(int n) const override {
    Carbon::Payload value{};
    value.id = n + 10;
    return value;
  }
};
inline int FromCpp(const Carbon::Middle& x) {
  Carbon::Payload value{};
  value.id = 7;
  return 100 * x.Make(5).id + x.Read(value);
}
inline int ThroughCarbon() {
  Leaf leaf;
  return 100 * Carbon::CallMake(&leaf) + Carbon::CallRead(&leaf);
}
''';

fn Run() {
  var m: Middle = {.base = Cpp.Root.Root()};
  Core.Print(CallMake(&m));
  Core.Print(CallRead(&m));
  Core.Print(Cpp.FromCpp(m));
  Core.Print(Cpp.ThroughCarbon());
}
