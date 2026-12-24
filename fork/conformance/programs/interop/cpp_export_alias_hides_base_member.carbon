// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   2
//
// KNOWN-FAIL: COMPILE-FAIL a C++ call of a function of a generic interface that the Carbon class has an alias of
//
// `d.Get()` is the function that `Derived` has an alias of. C++ does not have
// that function yet. It must not call the method of the base class instead, so
// the call is an error (F-054).

import Core library "io";
import Cpp;

interface Gen(T: type) {
  fn Get(self: Self) -> T;
}

base class Base {
  var b: i32;
  fn Get(self: Self) -> i32 { return self.b; }
}

class Derived {
  extend base: Base;
  impl as Gen(i32) {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
  alias Get = Gen(i32).Get;
}

inline Cpp '''
int UseGet(const Carbon::Derived& d) { return d.Get(); }
''';

fn Run() -> i32 {
  var d: Derived = {.base = {.b = 1}};
  Core.Print(d.Get());
  Core.Print(Cpp.UseGet(d));
  return 0;
}
