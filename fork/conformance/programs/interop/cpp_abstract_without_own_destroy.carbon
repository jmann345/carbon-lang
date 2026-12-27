// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL export tries to call Core.DestroyImpl.Op on an abstract root with no such impl
// EXPECT-EXIT: 1
//
// An abstract class can be the base of a C++ class. Completing its type
// requires no call to an undeclared destructor.

import Cpp;

abstract class Root {
  abstract fn Read(self) -> i32;
}

inline Cpp '''
int IsAbstract() { return __is_abstract(Carbon::Root); }
''';

fn Run() -> i32 { return Cpp.IsAbstract(); }
