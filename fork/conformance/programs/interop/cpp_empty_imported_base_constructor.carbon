// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: DIFF-MISMATCH Carbon leaves a gap between the empty Root base and the integer that can share its address
// EXPECT-EXIT: 0
//
// Native and Mixed have the same base and field. Root's constructor makes
// it a non-aggregate, so Carbon imports its size from Clang. A complete
// Root takes one byte. As a base it can share the address of the integer.

import Core library "io";
import Cpp inline '''c++
struct Root { Root() {} };
struct Native : Root { int n; };
inline Native Make(int n) { return {Root(), n}; }
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}
''';

class Mixed { extend base: Cpp.Root; var n: i32; }

inline Cpp '''c++
inline int Standard() { return __is_standard_layout(Carbon::Mixed); }
inline int Bytes() { return sizeof(Carbon::Mixed); }
inline int Read(const Carbon::Mixed* _Nonnull p) { return p->n; }
''';

fn Run() {
  var a: array(Cpp.Native, 2) = (Cpp.Make(37), Cpp.Make(53));
  Core.Print(Cpp.Gap(&a[0], &a[0].n));
  Core.Print(Cpp.Gap(&a[0], &a[1]));

  var b: array(Mixed, 2) = (
      {.base = Cpp.Root.Root(), .n = 37},
      {.base = Cpp.Root.Root(), .n = 53});
  Core.Print(Cpp.Standard());
  Core.Print(Cpp.Bytes());
  Core.Print(Cpp.Gap(&b[0].base, &b[0].n));
  Core.Print(Cpp.Gap(&b[0], &b[1]));
  Core.Print(Cpp.Read(&b[1]));
}
