// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
//
// Clang expands a call to `std::move`, `std::addressof` and their kind in place
// and emits no function for them. Carbon calls them like any other function.

import Core library "io";
import Cpp library "<memory>";
import Cpp library "<string>";
import Cpp library "<utility>";
import Cpp inline '''
struct Sly {
  auto operator&() -> Sly* { return nullptr; }
  int n = 11;
};
''';

class Point {
  var x: i32;
}

fn Run() -> i32 {
  var x: i32 = 7;
  Core.Print(Cpp.std.move(ref x));
  Core.Print(Cpp.std.forward(i32, ref x));
  Core.Print(Cpp.std.as_const(ref x));
  Core.Print(Cpp.std.move_if_noexcept(ref x));

  *Cpp.std.addressof(ref x).Get() = 8;
  Core.Print(x);
  var sly: Cpp.Sly;
  Core.Print(Cpp.std.addressof(ref sly).Get()->n);

  var p: Point = {.x = 9};
  Core.Print(Cpp.std.move(ref p).x);
  Core.Print(Cpp.std.as_const(ref p).x);

  var a: Cpp.std.string = Cpp.std.string.basic_string("hello");
  Core.Print(Cpp.std.as_const(ref a).size() as i32);
  let b: Cpp.std.string = Cpp.std.move(ref a);
  Core.Print(b.size() as i32);
  return 0;
}
