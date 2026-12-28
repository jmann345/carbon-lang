// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "owner";

import Cpp;

private var num: i32 = 10;
alias first = num;

inline Cpp '''c++
template <int* P> [[gnu::noinline]] inline int Next() {
  static int count = 0;
  return 100 * ++count + *P;
}
inline int InOwner() { return Next<&Carbon::num>(); }
''';

fn InOwner() -> i32 { return Cpp.InOwner(); }
