// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH specializations for a class and for an unnamed class with the same name from a typedef, in two blocks of a function, have one name in Clang and in Carbon, so the program calls the wrong function
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//
// `Box<A>` and `Box<B>` are two classes, and each has an `impl`. See
// `cpp_local_class_and_typedef_with_impls` for `A` and `B` themselves.

import Core library "io";
import Cpp inline '''c++
template <class T> struct Box { int value; };
template <class A, class B>
struct Pair {
  using First = Box<A>;
  using Second = Box<B>;
};

inline auto Make() {
  struct Point { int x; };
  Point outer{1};
  {
    typedef struct { int y; } Point;
    return Pair<decltype(outer), Point>();
  }
}
using BoxA = decltype(Make())::First;
using BoxB = decltype(Make())::Second;
''';

interface Name { fn Get(generic T: type) -> i32; }
impl Cpp.BoxA as Name { fn Get(generic T: type) -> i32 { return 1; } }
impl Cpp.BoxB as Name { fn Get(generic T: type) -> i32 { return 2; } }

fn Run() -> i32 {
  Core.Print(Cpp.BoxA.(Name.Get)(bool));
  Core.Print(Cpp.BoxB.(Name.Get)(bool));
  return 0;
}
