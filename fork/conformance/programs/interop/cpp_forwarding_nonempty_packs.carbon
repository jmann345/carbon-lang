// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
//
// Both calls have six function arguments. The explicit Prefix has two
// elements then one, moving Middle one position to the left. The deduced
// Tail grows from one pointer to two. Check each write after the call.

import Core library "io";
import Cpp inline '''c++
template <typename... Prefix, typename Middle, typename... Tail>
int Rebind(Prefix..., Middle&& middle, int& a, int& b, Tail&&... tail) {
  middle = &a;
  ((tail = &b), ...);
  return 10 * sizeof...(Prefix) + sizeof...(Tail);
}
''';

fn Run() {
  var old: i32 = 1;
  var a: i32 = 10;
  var b: i32 = 20;
  var p: i32* = &old;
  var q: i32* = &old;
  var r: i32* = &old;

  Core.Print(Cpp.Rebind(i32, i32, old, old, ref p, ref a, ref b, ref q));
  a = 11;
  b = 23;
  Core.Print(*p);
  Core.Print(*q);

  Core.Print(Cpp.Rebind(i32, old, ref q, ref a, ref b, ref p, ref r));
  a = 17;
  b = 37;
  Core.Print(*q);
  Core.Print(*p);
  Core.Print(*r);
}
