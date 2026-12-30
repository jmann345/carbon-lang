// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: OUTPUT-MISMATCH Carbon passes a return slot to a C++ virtual entry that returns the class in registers
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   15
//   15
//   25
//   25
//
// Leaf overrides Make in C++. Carbon inherits the override in Kept and
// replaces it in Again. C++ and Carbon call through Middle, whose small
// class result uses different calling conventions in the two languages.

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
}
fn Read(m: Middle*) -> i32 { return m->Make(5).id; }

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  Carbon::Payload Make(int n) const override {
    Carbon::Payload value{};
    value.id = n + 10;
    return value;
  }
};
''';

base class Kept { extend base: Cpp.Leaf; }
base class Again {
  extend base: Kept;
  override fn Make(unused self, n: i32) -> Payload {
    return {.id = n + 20, .padding = 0};
  }
}

inline Cpp '''c++
int ThroughCpp(const Carbon::Middle& m) { return m.Make(5).id; }
''';

fn Run() -> i32 {
  var k: Kept = {.base = Cpp.Leaf.Leaf()};
  var a: Again = {.base = {.base = Cpp.Leaf.Leaf()}};
  Core.Print(Cpp.ThroughCpp(k));
  Core.Print(Read(&k));
  Core.Print(Cpp.ThroughCpp(a));
  Core.Print(Read(&a));
  return 0;
}
