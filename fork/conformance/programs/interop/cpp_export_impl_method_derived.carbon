// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   2
//   2
//   1
//
// `d.Get()` needs an impl for the derived class in Carbon, so C++ has the member
// only once that impl is defined, and does not call the function of the base
// class instead (F-044). Then both call the derived class's function.

import Core library "io";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

base class Base {
  var b: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.b; }
  }
}

class Derived {
  extend base: Base;
  var d: i32;
}

inline Cpp '''
template <typename T> auto TryGet(const T& t, int) -> decltype(t.Get()) { return t.Get(); }
template <typename T> int TryGet(const T&, long) { return 0; }
int BeforeImpl(const Carbon::Derived& d) { return TryGet(d, 0); }
''';

impl Derived as HasGet {
  fn Get(self: Self) -> i32 { return self.d; }
}

inline Cpp '''
int AfterImpl(const Carbon::Derived& d) { return d.Get(); }
int OfBase(const Carbon::Base& b) { return b.Get(); }
''';

fn Run() -> i32 {
  var d: Derived = {.base = {.b = 1}, .d = 2};
  Core.Print(Cpp.BeforeImpl(d));
  Core.Print(Cpp.AfterImpl(d));
  Core.Print(d.Get());
  Core.Print(Cpp.OfBase(d));
  return 0;
}
