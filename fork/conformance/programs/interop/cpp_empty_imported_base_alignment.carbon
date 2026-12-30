// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: DIFF-MISMATCH an aligned empty C++ base gives arrays of derived Carbon classes the wrong stride
// EXPECT-EXIT: 0
//
// The complete base needs sixteen bytes of aligned storage. Inside a
// derived class the base can share its address with an integer. Compare
// a base-only array with an array that has the integer as well.

import Core library "io";
import Cpp inline '''c++
struct alignas(16) Root {};
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  auto first = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - first);
}
''';

class Bare { extend base: Cpp.Root; }
class Filled { extend base: Cpp.Root; var n: i32; }

inline Cpp '''c++
inline int BareAlign() { return alignof(Carbon::Bare); }
inline int FilledAlign() { return alignof(Carbon::Filled); }
inline int FilledBytes() { return sizeof(Carbon::Filled); }
''';

fn Run() {
  var a: array(Bare, 2) = ({.base = {}}, {.base = {}});
  var b: array(Filled, 2) = (
      {.base = {}, .n = 37}, {.base = {}, .n = 53});
  Core.Print(Cpp.BareAlign());
  Core.Print(Cpp.Gap(&a[0], &a[1]));
  Core.Print(Cpp.FilledAlign());
  Core.Print(Cpp.FilledBytes());
  Core.Print(Cpp.Gap(&b[0], &b[0].n));
  Core.Print(Cpp.Gap(&b[0], &b[1]));
}
