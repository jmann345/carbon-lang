// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — importing/calling C++ functions and methods
// COMPILE-ARGS: --clang-arg=-std=c++23
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   211
//   8
//   121
//   12
//   8
//
// Both calls pass five arguments. Change the explicit prefix length and
// keep one tail argument identical to the middle pointer variable. The
// other tail variable starts with the same pointee but has its own address.

import Core library "io";
import Cpp inline '''c++
template <typename T> using Id = T;
template <typename... Prefix, typename Mid, typename... Tail>
int Check(Id<Prefix>..., Id<Mid>&& mid, int& a, Id<Tail>&&... tail) {
  mid = &a;
  return 100 * sizeof...(Prefix) + 10 * sizeof...(Tail) +
         (0 + ... + (&mid == &tail && tail == &a));
}
''';

fn Run() {
  var old: i32 = 1;
  var a: i32 = 7;
  var b: i32 = 11;
  var p: i32* = &old;
  Core.Print(Cpp.Check(i32, i32, old, old, ref p, ref a, ref p));
  a = 8;
  Core.Print(*p);

  var q: i32* = &a;
  Core.Print(Cpp.Check(i32, old, ref p, ref b, ref p, ref q));
  b = 12;
  Core.Print(*p);
  Core.Print(*q);
}
