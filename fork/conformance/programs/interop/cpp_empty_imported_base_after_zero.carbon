// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//
// A zero-size field can leave the next field at offset zero. The
// second Root still needs an address distinct from the base.

import Core library "io";
import Cpp inline '''c++
struct Root { Root() {} };
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}
''';

class ZeroArray { extend base: Cpp.Root; var z: array(i8, 0); var m: Cpp.Root; }
class ZeroTuple { extend base: Cpp.Root; var z: (); var m: Cpp.Root; }

fn Run() {
  var a: ZeroArray = {.base = Cpp.Root.Root(), .z = (), .m = Cpp.Root.Root()};
  Core.Print(Cpp.Gap(&a.base, &a.m));
  var b: ZeroTuple = {.base = Cpp.Root.Root(), .z = (), .m = Cpp.Root.Root()};
  Core.Print(Cpp.Gap(&b.base, &b.m));
}
