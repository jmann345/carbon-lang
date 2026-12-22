// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: RUN-FAIL C++ does not destroy a field of a generic class in an exported Carbon class
// EXPECT-EXIT: 1
//
// A C++ local variable of a Carbon class destroys each field once, also a field
// whose class is generic: the fields of a value are destroyed when the value
// goes out of scope (docs/design/classes.md, "Data members have an order").

import Cpp;

class Tracked(T: type) {
  var value: T;
  var destroyed: i32*;
  impl as Core.DestroyImpl {
    fn Op(ref self) { ++*self.destroyed; }
  }
}

class Holder { var field: Tracked(i32); }

fn MakeHolder(destroyed: i32*) -> Holder {
  return {.field = {.value = 1, .destroyed = destroyed}};
}

inline Cpp '''c++
inline void MakeAndDestroy(int* _Nonnull destroyed) {
  Carbon::Holder holder = Carbon::MakeHolder(destroyed);
}
''';

fn Run() -> i32 {
  var destroyed: i32 = 0;
  Cpp.MakeAndDestroy(&destroyed);
  return destroyed;
}
