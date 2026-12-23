// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the compiler crashes on a class with virtual functions that extends a C++ class without them, if a class that C++ sees has a field of it
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//
// `Middle` adds the first virtual function to a C++ class. `Owner` has a field of
// that type, and C++ needs the layout of `Owner` for its vtable.

import Core library "io";
import Cpp inline '''c++
struct Plain { int id; explicit Plain(int id) : id(id) {} };
struct Virtual {
  int id;
  explicit Virtual(int id) : id(id) {}
  virtual ~Virtual() {}
};
''';

base class Middle {
  extend base: Cpp.Plain;
  virtual fn Get(self) -> i32 { return 5; }
}

class Owner {
  extend base: Cpp.Virtual;
  var field: Middle;
}

fn MakeMiddle() -> Middle { return {.base = Cpp.Plain.Plain(1)}; }

fn Run() -> i32 {
  var owner: Owner = {.base = Cpp.Virtual.Virtual(2), .field = MakeMiddle()};
  Core.Print(owner.field.Get());
  return 0;
}
