// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: RUN-FAIL C++ does not run the destructor of the base of an exported Carbon class if the base is a generic class
// EXPECT-EXIT: 1
//
// A C++ local variable of a Carbon class destroys its base once, also if the
// class of the base is generic: an object is destroyed with all its subobjects,
// of which `.base` is one (docs/design/values.md, "`Core.SubobjectDestroy`").

import Cpp;

base class Tracked(T: type) {
  var value: T;
  var destroyed: i32*;
  impl as Core.DestroyImpl {
    fn Op(ref self) { ++*self.destroyed; }
  }
}

class Derived { extend base: Tracked(i32); }

fn MakeDerived(destroyed: i32*) -> Derived {
  return {.base = {.value = 1, .destroyed = destroyed}};
}

inline Cpp '''c++
inline void MakeAndDestroy(int* _Nonnull destroyed) {
  Carbon::Derived derived = Carbon::MakeDerived(destroyed);
}
''';

fn Run() -> i32 {
  var destroyed: i32 = 0;
  Cpp.MakeAndDestroy(&destroyed);
  return destroyed;
}
