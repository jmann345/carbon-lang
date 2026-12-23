// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//   13
//
// A C++ object at namespace scope is constructed before `Run`, whether or not
// the same file has a file-scope Carbon variable that is initialized at run
// time, and before that variable is initialized, so its initializer can use the
// object. "Accessing global variables" in
// docs/design/interoperability/README.md: a C++ variable can be read like any
// other, and C++ gives the two objects the values 6 and 7.

import Core library "io";
import Cpp inline '''c++
struct Counter {
  explicit Counter(int start) : value(start) {}
  int value;
};
inline Counter first(6);
Counter second(7);
''';

fn Add() -> i32 { return Cpp.first.value + Cpp.second.value; }

var total: i32 = Add();

fn Run() -> i32 {
  Core.Print(Cpp.first.value);
  Core.Print(Cpp.second.value);
  Core.Print(total);
  return 0;
}
