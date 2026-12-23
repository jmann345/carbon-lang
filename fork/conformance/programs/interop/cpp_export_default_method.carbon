// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// KNOWN-FAIL: OUTPUT-MISMATCH C++ calls the function of the base class where the derived class takes the `default fn` of the interface
//
// `Derived` has an impl of its own, which takes `Get` from the interface's
// `default fn`, so Carbon's `d.Get()` is 7. C++ must call the same function, or
// report that it cannot. Such a function is not exported yet, so C++ goes on to
// the member of its base class (F-044).

import Core library "io";
import Cpp;

interface HasGet {
  default fn Get(unused self: Self) -> i32 { return 7; }
}

base class Base {
  var b: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.b; }
  }
}

class Derived {
  extend base: Base;
  impl as HasGet {}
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
