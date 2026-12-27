// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL without string_view the string result leaves the next virtual at the wrong slot
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   7
//   7
//   5
//   9
//   9
//
// This file never includes string_view. A C++ leaf overrides the scalar
// following the hidden result and inherits the original Name implementation.

import Core library "io";
import Cpp inline '''c++
struct Root { virtual ~Root() {} };
''';

base class Label {
  extend base: Cpp.Root;
  virtual fn Name(unused self) -> str { return "shape"; }
  virtual fn Code(unused self) -> i32 { return 7; }
}

inline Cpp '''c++
struct Leaf : Carbon::Label {
  int Code() const override { return 9; }
};
inline Carbon::Label* _Nonnull GetLeaf() {
  static Leaf leaf;
  return &leaf;
}
inline int ReadCode(const Carbon::Label* _Nonnull x) { return x->Code(); }
''';

fn Inspect(x: Label*) {
  Core.Print(x->Name().Size() as i32);
  Core.Print(x->Code());
  Core.Print(Cpp.ReadCode(x));
}

fn Run() -> i32 {
  var label: Label = {.base = Cpp.Root.Root()};
  Inspect(&label);
  Inspect(Cpp.GetLeaf());
  return 0;
}
