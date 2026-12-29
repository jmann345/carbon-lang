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
//   5
//   6
//
// A class and an unnamed class with a typedef name, both `Point`, in two blocks of
// one function. Clang mangles both as `Make()::Point`, but they are two classes,
// and each has its own `impl`s. The same holds for members of two such classes.

import Core library "io";
import Cpp inline '''c++
template <class A, class B>
struct Pair {
  using First = A;
  using Second = B;
};

inline auto Make() {
  struct Point { int x; };
  Point outer{1};
  {
    typedef struct { int y; } Point;
    return Pair<decltype(outer), Point>();
  }
}
using A = decltype(Make())::First;
using B = decltype(Make())::Second;

inline auto MakeInner() {
  struct Outer { struct Inner { int x; }; };
  Outer::Inner outer{1};
  {
    typedef struct { struct Inner { int y; }; } Outer;
    return Pair<decltype(outer), Outer::Inner>();
  }
}
using InnerA = decltype(MakeInner())::First;
using InnerB = decltype(MakeInner())::Second;
''';

interface Generic { fn Get(generic T: type) -> i32; }
impl Cpp.A as Generic { fn Get(generic T: type) -> i32 { return 1; } }
impl Cpp.B as Generic { fn Get(generic T: type) -> i32 { return 2; } }

interface Name { fn Get() -> i32; }
impl Cpp.A as Name { fn Get() -> i32 { return 3; } }
impl Cpp.B as Name { fn Get() -> i32 { return 4; } }

class Wrap(T: type) {}
impl Wrap(Cpp.A) as Generic { fn Get(generic T: type) -> i32 { return 5; } }
impl Wrap(Cpp.B) as Generic { fn Get(generic T: type) -> i32 { return 6; } }

fn Run() -> i32 {
  Core.Print(Cpp.A.(Generic.Get)(bool));
  Core.Print(Cpp.B.(Generic.Get)(bool));
  Core.Print(Cpp.A.(Name.Get)());
  Core.Print(Cpp.B.(Name.Get)());
  Core.Print(Wrap(Cpp.A).(Generic.Get)(bool));
  Core.Print(Wrap(Cpp.B).(Generic.Get)(bool));
  return 0;
}
