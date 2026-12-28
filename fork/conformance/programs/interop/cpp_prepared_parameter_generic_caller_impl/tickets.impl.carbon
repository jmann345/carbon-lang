// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

impl library "tickets";

import Cpp;

inline Cpp '''c++
int Take(Carbon::Ticket t) noexcept {
  t.id += 10;
  return t.id;
}
''';

fn Direct(n: i32) -> i32 { return Cpp.Take(Make(n)); }

private fn Via[T: type](unused tag: T, n: i32) -> i32 {
  return Cpp.Take(Make(n));
}

fn Indirect(n: i32) -> i32 { return Via(true, n); }
