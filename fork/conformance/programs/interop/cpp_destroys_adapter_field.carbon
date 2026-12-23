// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: RUN-FAIL C++ does not destroy a field of an adapter class in an exported Carbon class
// EXPECT-EXIT: 1
//
// A C++ local variable of a Carbon class destroys each field once, also a field
// whose class adapts another one: an adapter has the data representation of the
// adapted type (docs/design/classes.md, "Adapters"), which is a subobject with
// a destructor (docs/design/values.md, "`Core.StaticDestroy`").

import Cpp;

class Tracked {
  var destroyed: i32*;
  impl as Core.DestroyImpl { fn Op(ref self) { ++*self.destroyed; } }
}

class Adapter { adapt Tracked; }

class Holder { var field: Adapter; }

fn MakeHolder(destroyed: i32*) -> Holder {
  return {.field = ({.destroyed = destroyed} as Tracked) as Adapter};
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
