// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   7
//   8
//   9
//
// C++ can use a class or a function that is three classes deep first, also if
// the outermost class names the second one, which has no member but classes.

import Core library "io";
import Cpp;

inline Cpp '''c++
using Function = int (* _Nonnull)();
inline int Call(Function f) { return f(); }
''';

class A {
  class Middle {
    class Deep { fn F() -> i32 { return 5; } }
  }
  var p: Middle*;
}

class B {
  class Middle {
    class Deep { class Deepest { var i: i32; } }
  }
  var p: Middle*;
}
fn MakeFromB(i: i32) -> B.Middle.Deep.Deepest { return {.i = i}; }

base class C {
  class Middle {
    class Deep { class Deepest { var i: i32; } }
  }
  virtual fn F(unused self: Self, unused m: Middle*) -> i32 { return 0; }
}
fn MakeFromC(i: i32) -> C.Middle.Deep.Deepest { return {.i = i}; }

class D {
  class Middle {
    class Deep { class Deepest { var i: i32; } }
  }
  var p: Middle*;
}
fn MakeFromD(i: i32) -> D.Middle.Deep.Deepest { return {.i = i}; }

inline Cpp '''c++
int UseB() { return Carbon::MakeFromB(7).i; }
int UseC() { return Carbon::MakeFromC(8).i; }
// Here C++ uses the outermost class first.
static_assert(sizeof(Carbon::D) == sizeof(void*));
int UseD() { return Carbon::MakeFromD(9).i; }
''';

fn Run() -> i32 {
  let f: Cpp.Function = A.Middle.Deep.F;
  Core.Print(Cpp.Call(f));
  Core.Print(Cpp.UseB());
  Core.Print(Cpp.UseC());
  Core.Print(Cpp.UseD());
  return 0;
}
