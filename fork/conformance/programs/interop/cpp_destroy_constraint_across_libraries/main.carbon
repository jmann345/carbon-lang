// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   1
//   8
//   2
//   0
//
// A class of the library has a C++ class as an argument that has to be
// destroyable. Its `impl` is the C++ destructor. Both files have the same type,
// and this file destroys the objects.

import Core library "io";
import Cpp inline '''c++
struct Lock {
  explicit Lock(int* _Nonnull count) : count(count) { ++*count; }
  Lock(const Lock& other) : count(other.count) { ++*count; }
  ~Lock() { --*count; }
  int* _Nonnull count;
};
''';
import library "guard";

fn Use(count: i32*) {
  var first: Guard(Cpp.Lock) = MakeGuard(count, 7);
  Core.Print(first.Id());
  Core.Print(*count);
  var second: Guard(Cpp.Lock) = {.id = 8, .held = Cpp.Lock.Lock(count)};
  Core.Print(IdOf(&second));
  Core.Print(*count);
}

fn Run() -> i32 {
  var count: i32 = 0;
  Use(&count);
  Core.Print(count);
  return 0;
}
