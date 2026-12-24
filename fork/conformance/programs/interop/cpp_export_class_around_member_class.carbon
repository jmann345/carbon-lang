// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   7
//   7
//   0
//   4
//   8
//
// C++ first uses a class that has a field of the type of a member class, and the
// enclosing class has a field or a virtual function with that class.

import Core library "io";
import Cpp;

inline Cpp '''c++
template <typename T> int SizeOf(const T&) { return sizeof(T); }
template <typename T> T Id(T t) { return t; }
template <typename T> int IsNull(T* _Nonnull) { return 0; }
''';

class Holder(T: type) { var v: T; }

class Outer {
  class Inner { var i: i32; }
  var h: Holder(Inner);
}

fn Make() -> Holder(Outer.Inner) { return {.v = {.i = 7}}; }

class Middle;
base class OuterWithVirtual {
  class Inner { var i: i32; }
  virtual fn F(unused self: Self, unused m: Middle*) -> i32 { return 1; }
}
class Middle { var inner: OuterWithVirtual.Inner; }

inline Cpp '''c++
int UseMake() { return Carbon::Make().v.i; }
''';

fn Run() -> i32 {
  var h: Holder(Outer.Inner) = {.v = {.i = 7}};
  Core.Print(Cpp.SizeOf(h));
  Core.Print(Cpp.Id(h).v.i);
  Core.Print(Cpp.UseMake());
  var inner: OuterWithVirtual.Inner = {.i = 8};
  Core.Print(Cpp.IsNull(&inner));
  var middle: Middle = {.inner = {.i = 8}};
  Core.Print(Cpp.SizeOf(middle));
  Core.Print(Cpp.Id(middle).inner.i);
  return 0;
}
