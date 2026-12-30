// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — synthesizing Carbon overloads for imported C++ types
// EXPECT-EXIT: 0
//
// Only the Box operand can trigger C++ lookup. Its conversion distinguishes
// a const lvalue from a mutable lvalue and a temporary. The two additions
// also distinguish the operator from built-in addition after a conversion.

import Cpp inline '''c++
template <typename T>
struct Box {
  T value;
  operator T() & { return value + 1; }
  operator T() const& { return value; }
  operator T() const&& { return value + 2; }

  T operator-() const { return -value; }
  T operator+(T n) const { return value + 2 * n; }
  friend T operator+(T n, const Box& box) { return 2 * box.value + n; }
};
using Number = Box<int>;
inline Number Make() { return {7}; }
''';

fn Inspect(p: const Cpp.Number*) -> i32 {
  let read: i32 = *p;
  if (read != 7) { return 1; }
  if (-(*p) != -7) { return 2; }
  if (*p + (3 as i32) != 13) { return 3; }
  if ((3 as i32) + *p != 17) { return 4; }
  return 0;
}

fn Run() -> i32 {
  var number: Cpp.Number = Cpp.Make();
  let direct: i32 = number;
  if (direct != 8) { return 5; }
  return Inspect(&number);
}
