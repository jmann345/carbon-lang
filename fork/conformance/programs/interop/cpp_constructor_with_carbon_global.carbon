// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH the constructor of a C++ global never runs in a file that also initializes a Carbon variable at run time
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   6
//   7
//
// A C++ object at namespace scope is constructed before `Run`, whether or not
// the same file has a file-scope Carbon variable that is initialized at run time.
// "Accessing global variables" in docs/design/interoperability/README.md: a C++
// variable can be read like any other, and C++ gives it the value 6 here.

import Core library "io";
import Cpp inline '''c++
struct Counter {
  Counter() : value(6) {}
  int value;
};
inline Counter counter;
''';

fn Seed() -> i32 { return 7; }

var total: i32 = Seed();

fn Run() -> i32 {
  Core.Print(Cpp.counter.value);
  Core.Print(total);
  return 0;
}
