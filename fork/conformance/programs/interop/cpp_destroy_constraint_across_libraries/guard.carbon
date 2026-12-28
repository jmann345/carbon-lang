// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "guard";

import Cpp inline '''c++
struct Lock {
  explicit Lock(int* _Nonnull count) : count(count) { ++*count; }
  Lock(const Lock& other) : count(other.count) { ++*count; }
  ~Lock() { --*count; }
  int* _Nonnull count;
};
''';

// Holds a value, and destroys it with itself.
class Guard(T: Core.Destroy) {
  var id: i32;
  var held: T;

  fn Id(ref self) -> i32 { return self.id; }
}

fn MakeGuard(count: i32*, id: i32) -> Guard(Cpp.Lock) {
  return {.id = id, .held = Cpp.Lock.Lock(count)};
}

fn IdOf(guard: Guard(Cpp.Lock)*) -> i32 { return guard->id; }
