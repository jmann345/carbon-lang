// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Functions: C++ interop — exporting Carbon functions/methods to C++
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   18
//
// Carbon found the declarations introduced by the two using-declarations.
// A later overload in lib must leave that set unchanged. Both template
// specializations must come from detail.

import Core library "io";
import Cpp;

inline Cpp '''c++
inline int Pick(int) { return 7; }
template <typename T> inline int Size(T) { return 100; }
namespace detail {
inline int Pick(int) { return 1; }
template <typename T> inline int Size(T) { return sizeof(T); }
}
namespace lib {
using detail::Pick;
using detail::Size;
}
''';

namespace N;
alias Other = Cpp.lib.Pick;
alias N.Pick = Other;
alias N.Size = Cpp.lib.Size;

inline Cpp '''c++
namespace lib { inline int Pick(double) { return 2; } }
namespace client {
using Carbon::N::Pick;
using Carbon::N::Size;
int A() { double d = 0.5; return Pick(d); }
int B() { return Size('a') * 10 + Size(1.0); }
}
''';

fn Run() -> i32 {
  Core.Print(Cpp.client.A());
  Core.Print(Cpp.client.B());
  return 0;
}
