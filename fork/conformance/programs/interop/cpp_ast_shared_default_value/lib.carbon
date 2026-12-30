// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "lib";

import Cpp;

// This is too large to be inlined, so `With` keeps a call of it.
fn F(a: i32 = 41) -> i32 {
  var s: i32 = a;
  if (s % 3 == 1) { s = s * 3 + a; }
  if (s % 4 == 1) { s = s * 4 + a; }
  if (s % 5 == 1) { s = s * 5 + a; }
  if (s % 6 == 1) { s = s * 6 + a; }
  return s;
}

inline Cpp '''c++
inline int With(int i) {
  if (__builtin_expect(i > 100, 0)) return Carbon::F(i);
  return i;
}
// Only the other file uses this.
inline int Without() { return Carbon::F(); }
''';

fn Use(i: i32) -> i32 { return Cpp.With(i); }
