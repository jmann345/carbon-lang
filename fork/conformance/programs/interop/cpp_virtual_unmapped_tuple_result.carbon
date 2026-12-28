// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL without a C++ type for the tuple result, the next virtual has the wrong slot
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   34
//   7
//   7
//
// The tuple result has no mapped C++ signature. The next scalar method
// must stay at the same index even when the first method is hidden.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

base class Label {
  extend base: Cpp.Root;
  virtual fn Pair(unused self, n: i32) -> (i32, i32) {
    return (n, n + 1);
  }
  virtual fn Code(unused self) -> i32 { return 7; }
}

inline Cpp '''c++
inline int ReadCode(const Carbon::Label& x) { return x.Code(); }
''';

fn ReadPair(x: Label*) -> i32 {
  let p: (i32, i32) = x->Pair(3);
  return 10 * p.0 + p.1;
}
fn Code(x: Label*) -> i32 { return x->Code(); }

fn Run() -> i32 {
  var label: Label = {.base = Cpp.Root.Root()};
  Core.Print(ReadPair(&label));
  Core.Print(Code(&label));
  Core.Print(Cpp.ReadCode(label));
  return 0;
}
