// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// COMPILE-ARGS: --optimize=speed
// KNOWN-FAIL: OUTPUT-MISMATCH Carbon passes a return slot to a C++ virtual entry that returns the class in registers
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   12
//   15
//   22
//   25
//
// Only the call through Middle uses a Carbon virtual signature. The C++
// call through Leaf uses the visible method. Both must update the same
// receiver when a Carbon class directly overrides the reimported method.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

class Result { var id: i32; var padding: i64; }
fn MakeResult(id: i32) -> Result { return {.id = id, .padding = 0}; }
base class Middle {
  extend base: Cpp.Root;
  virtual fn Next(unused ref self, unused n: i32) -> Result {
    return MakeResult(99);
  }
}
fn Step(m: Middle*) -> i32 { return m->Next(3).id; }

inline Cpp '''c++
struct Leaf : Carbon::Middle {
  int total = 10;
  Carbon::Result Next(int n) & override {
    total += n;
    return Carbon::MakeResult(total);
  }
};
''';

base class Kept { extend base: Cpp.Leaf; }
base class Again {
  extend base: Cpp.Leaf;
  var current: i32;
  override fn Next(ref self, n: i32) -> Result {
    self.current += n;
    return MakeResult(self.current);
  }
}

inline Cpp '''c++
int ThroughLeaf(Leaf& x) { return x.Next(2).id; }
int ThroughMiddle(Carbon::Middle& x) { return Carbon::Step(&x); }
''';

fn Run() -> i32 {
  var k: Kept = {.base = Cpp.Leaf.Leaf()};
  var a: Again = {.base = Cpp.Leaf.Leaf(), .current = 20};
  Core.Print(Cpp.ThroughLeaf(ref k));
  Core.Print(Cpp.ThroughMiddle(ref k));
  Core.Print(Cpp.ThroughLeaf(ref a));
  Core.Print(Cpp.ThroughMiddle(ref a));
  return 0;
}
