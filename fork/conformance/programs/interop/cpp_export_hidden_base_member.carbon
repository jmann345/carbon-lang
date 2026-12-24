// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   1
//   1
//   7
//
// Where a Carbon class declares a name for something that C++ cannot have, C++
// does not find the member of the base class under it (F-054). C++ can still
// detect that, call the member of the base class by its full name, and declare
// a member of its own in a derived class.

import Core library "io";
import Cpp;

base class Base {
  var b: i32;
  fn Limit(self: Self) -> i32 { return self.b; }
}

base class Derived {
  extend base: Base;
  let Limit: i32 = 5;
}

inline Cpp '''
template <typename T> auto TryLimit(const T& t, int) -> decltype(t.Limit()) { return t.Limit(); }
template <typename T> int TryLimit(const T&, long) { return 0; }
int OfDerived(const Carbon::Derived& d) { return TryLimit(d, 0); }
int OfBase(const Carbon::Base& b) { return TryLimit(b, 0); }
int Qualified(const Carbon::Derived& d) { return d.Carbon::Base::Limit(); }
struct Own : Carbon::Derived { int Limit() const { return 7; } };
int OfOwn() { return Own().Limit(); }
''';

fn Run() -> i32 {
  var d: Derived = {.base = {.b = 1}};
  Core.Print(Cpp.OfDerived(d));
  Core.Print(Cpp.OfBase(d));
  Core.Print(Cpp.Qualified(d));
  Core.Print(Cpp.OfOwn());
  return 0;
}
