// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// EXPECT-EXIT: 0
//
// The first pointer precedes the empty pack. Two fixed targets separate
// that pack from the two trailing pointers. All three writes must survive.

import Core library "io";
import Cpp inline '''c++
template <typename Head, typename... Gap, typename... Tail>
int Rebind(Head&& first, Gap&&..., int& left, int& right, Tail&&... rest) {
  first = &left;
  ((rest = &right), ...);
  return 10 * sizeof...(Gap) + sizeof...(Tail);
}

template <typename... Gap, typename... Tail>
int Sum(int start, Gap&&..., const Tail&... rest) {
  return (start + ... + *rest);
}
''';

fn Run() {
  var old: i32 = 1;
  var a: i32 = 3;
  var b: i32 = 7;
  var p: i32* = &old;
  var q: i32* = &old;
  var r: i32* = &old;
  Core.Print(Cpp.Rebind(ref p, ref a, ref b, ref q, ref r));
  a = 5;
  b = 11;
  Core.Print(*p);
  Core.Print(*q);
  Core.Print(*r);
  Core.Print(Cpp.Sum(100 as i32, p, q, r));
}
