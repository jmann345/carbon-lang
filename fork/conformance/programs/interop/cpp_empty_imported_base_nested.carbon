// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//   4
//   4
//   1
//
// A class, tuple or struct field starts with a second Root. The last
// case repeats both a Carbon base and its imported root.

import Core library "io";
import Cpp inline '''c++
struct Root { Root() {} };
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}
''';

class In { var r: Cpp.Root; var n: i32; }
class O { extend base: Cpp.Root; var i: In; }
class T { extend base: Cpp.Root; var t: (Cpp.Root, i32); }
class S { extend base: Cpp.Root; var s: {.r: Cpp.Root, .n: i32}; }
base class Mid { extend base: Cpp.Root; }
class M { extend base: Mid; var m: Mid; }

fn Run() {
  var o: O = {.base = Cpp.Root.Root(), .i = {.r = Cpp.Root.Root(), .n = 1}};
  Core.Print(Cpp.Gap(&o.base, &o.i.r));
  var t: T = {.base = Cpp.Root.Root(), .t = (Cpp.Root.Root(), 1)};
  Core.Print(Cpp.Gap(&t.base, &t.t.0));
  var s: S = {.base = Cpp.Root.Root(), .s = {.r = Cpp.Root.Root(), .n = 1}};
  Core.Print(Cpp.Gap(&s.base, &s.s.r));
  var m: M = {.base = {.base = Cpp.Root.Root()}, .m = {.base = Cpp.Root.Root()}};
  Core.Print(Cpp.Gap(&m.base, &m.m));
}
