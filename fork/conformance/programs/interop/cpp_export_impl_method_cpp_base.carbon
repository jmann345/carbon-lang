// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   3
//   3
//
// A C++ class that derives from a Carbon class has the function of the class's
// impl as a member, also for a Carbon class that extends the C++ class (F-044).
// `x.Get()` is that member in Carbon and in C++, unless `x`'s class extends an
// impl of its own, which makes the name ambiguous in both.

import Core library "io";
import Cpp;

interface HasGet {
  fn Get(self: Self) -> i32;
}

base class Val {
  var v: i32;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.v; }
  }
}

inline Cpp '''
struct D : Carbon::Val {
  D() { v = 1; }
};
struct Plain {
  int w = 3;
};
''';

class X {
  extend base: Cpp.D;
  impl as HasGet {
    fn Get(unused self: Self) -> i32 { return 2; }
  }
}

class Y {
  extend base: Cpp.Plain;
  extend impl as HasGet {
    fn Get(self: Self) -> i32 { return self.w; }
  }
}

inline Cpp '''
int CallX(const Carbon::X& x) { return x.Get(); }
int CallY(const Carbon::Y& y) { return y.Get(); }
''';

fn Run() -> i32 {
  var x: X = {.base = Cpp.D.D()};
  Core.Print(x.Get());
  Core.Print(Cpp.CallX(x));
  var y: Y = {.base = Cpp.Plain.Plain()};
  Core.Print(y.Get());
  Core.Print(Cpp.CallY(y));
  return 0;
}
