// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

package Q library "indirect";

import Core library "io";
import Cpp inline '''c++
#include <cstdio>
#include <typeinfo>
''';
import library "shapes";

// This file has its own part of the namespace.
namespace Q;
class Q.Local { var n: i32; }

inline Cpp '''c++
int ReadInIndirect(const Carbon::HasInner& c, const Carbon::HasFirst& a,
        const Carbon::HasSecond& b) {
  std::puts(typeid(Carbon::HasFirst::first).name());
  std::puts(typeid(Carbon::HasSecond::second).name());
  return c.inner.n * 100 + a.first.n * 10 + b.second.n;
}
''';

fn ReadInIndirect() {
  Core.Print(Cpp.ReadInIndirect(MakeInner(1), MakeFirst(2), MakeSecond(3)));
}
