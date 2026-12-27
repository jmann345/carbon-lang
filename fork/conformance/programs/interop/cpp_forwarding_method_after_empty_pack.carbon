// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
//
// After the receiver, Prefix consumes no arguments. The scalar binds to
// first, and each pointer in the trailing pack receives a distinct address.

import Core library "io";
import Cpp inline '''c++
struct Shifter {
  int calls = 0;

  template <typename... Prefix, typename... Pointers>
  int Shift(Prefix&&..., int& first, Pointers&&... pointers) {
    first += ++calls;
    int* saved[] = {&first, pointers...};
    int i = 0;
    ((pointers = saved[i++]), ...);
    return *saved[i];
  }
};
''';

fn Run() {
  var s: Cpp.Shifter = Cpp.Shifter.Shifter();
  var a: i32 = 10;
  var b: i32 = 20;
  var c: i32 = 30;
  var d: i32 = 40;
  var p: i32* = &b;
  var q: i32* = &c;
  var r: i32* = &d;

  Core.Print(s.Shift(ref a, ref p, ref q, ref r));
  Core.Print(s.calls);
  Core.Print(a);
  a = 99;
  Core.Print(*p);
  Core.Print(*q);
  Core.Print(*r);
}
