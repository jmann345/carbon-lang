// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: COMPILE-FAIL a C++ class that defines only `operator==` cannot provide `!=`, which the field-wise comparison of a struct needs ("Rewriting operator!= using operator== is not supported")
// EXPECT-EXIT: 3
//
// A struct with a field of a C++ class type is compared field by field, the
// field with the class's `operator==` (docs/design/classes.md, "Operations
// performed field-wise").

import Cpp;

inline Cpp '''c++
struct Pt {
  int x;
  bool operator==(const Pt& other) const { return x == other.x; }
};
inline Pt MakePt(int x) { return Pt{x}; }
''';

fn Run() -> i32 {
  let s: {.p: Cpp.Pt, .k: i32} = {.p = Cpp.MakePt(1), .k = 2};
  let t: {.p: Cpp.Pt, .k: i32} = {.p = Cpp.MakePt(1), .k = 2};
  let u: {.p: Cpp.Pt, .k: i32} = {.p = Cpp.MakePt(5), .k = 2};
  var r: i32 = 0;
  if (s == t) { r = r + 1; }
  if (s != u) { r = r + 2; }
  return r;
}
