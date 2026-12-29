// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//
// Two lambdas and two classes without a name are written once, in one macro. They are
// different types, so each is another argument of a generic function or class.

import Core library "io";
import Cpp inline '''c++
#define LIST(X) X(One, 1) X(Two, 2)
#define DEFINE(name, n)                       \
  static auto name##Fn = [] { return n; };    \
  using name##Lambda = decltype(name##Fn);    \
  struct { int value; } name##Object;         \
  using name = decltype(name##Object);
LIST(DEFINE)
template <class T>
struct Call {
  static int Get() {
    T* p = nullptr;
    return (*p)();
  }
};
''';

fn Get(template T: type) -> i32 { return Cpp.Call(T).Get(); }

class Wrap(T: type) {}

interface Name { fn Get() -> i32; }
impl Wrap(Cpp.One) as Name { fn Get() -> i32 { return 3; } }
impl Wrap(Cpp.Two) as Name { fn Get() -> i32 { return 4; } }

fn Run() -> i32 {
  Core.Print(Get(Cpp.OneLambda));
  Core.Print(Get(Cpp.TwoLambda));
  Core.Print(Wrap(Cpp.One).(Name.Get)());
  Core.Print(Wrap(Cpp.Two).(Name.Get)());
  return 0;
}
