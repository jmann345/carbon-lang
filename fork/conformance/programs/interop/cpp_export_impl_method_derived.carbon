// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   2
//   1
//
// A derived class has the interface's members through its base class, and
// `d.Get()` calls the function of the derived class's own impl, in C++ as in
// Carbon (F-044). An `impl` that is declared after a first use from C++ counts
// for the later uses: before it, C++ finds the member of the C++ base class.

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
int BeforeImpl(const Carbon::Derived& d) { return d.Get(); }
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
