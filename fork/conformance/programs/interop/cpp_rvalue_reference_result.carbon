// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// KNOWN-FAIL: RUN-FAIL the result of a C++ function that returns `T&&` is taken for an lvalue
// EXPECT-EXIT: 22
//
// The result of a C++ function that returns `T&&` selects the `T&&` overload: a
// call is resolved under C++'s rules, exactly
// (docs/design/interoperability/README.md, "Overload resolution"). It selects
// the `T&&` constructor too, as in C++; the page does not say that.

import Cpp inline '''c++
struct Text {
  int made_by = 0;
  Text() {}
  Text(const Text&) : made_by(1) {}
  Text(Text&&) : made_by(2) {}
};
inline Text&& Give(Text& t) { return static_cast<Text&&>(t); }
inline int Take(const Text&) { return 1; }
inline int Take(Text&&) { return 2; }
''';

fn Run() -> i32 {
  var a: Cpp.Text;
  var b: Cpp.Text = Cpp.Give(ref a);
  return 10 * b.made_by + Cpp.Take(Cpp.Give(ref a));
}
