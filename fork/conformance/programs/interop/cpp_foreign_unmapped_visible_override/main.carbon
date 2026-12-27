// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — bi-directional inheritance, hierarchy roots, abstract/final/virtual mapping
// KNOWN-FAIL: COMPILE-FAIL the defining file cannot map the return type, and the files disagree about the next virtual slot
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   9
//   4
//   89
//
// Only this file includes <string_view>. Force the mapped declaration
// of Revised without depending on a direct call to its method.

import Core library "io";
import Cpp inline '''c++
#include <string_view>
#ifndef CARBON_TEST_ORIGIN
#define CARBON_TEST_ORIGIN
struct Origin { virtual ~Origin() {} };
#endif
''';
import library "label";

inline Cpp '''c++
static_assert(sizeof(Carbon::Revised) > 0);
inline int Qualified(const Carbon::Label* _Nonnull x) {
  using Base = Carbon::Label;
  return static_cast<int>(x->Base::Name().size());
}
inline int Virtual(const Carbon::Label* _Nonnull x) {
  return 10 * static_cast<int>(x->Name().size()) + x->Code();
}
''';

fn Run() {
  let label: Label* = GetLabel();
  Core.Print(label->Name().Size() as i32);
  Core.Print(label->Code());
  Core.Print(Cpp.Qualified(label));
  Core.Print(Cpp.Virtual(label));
}
