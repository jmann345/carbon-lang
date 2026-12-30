// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   10
//   7
//   16
//
// A stateless comparator needs no constructor work. Empty braces can
// initialize it inside a Carbon field and through two overlapping C++
// members. The aligned enclosing objects still have their native stride.

import Core library "io";
import Cpp inline '''c++
struct Less {
  bool operator()(int a, int b) const { return a < b; }
};

struct Sorter {
  [[no_unique_address]] Less less;
  int Min(int a, int b) const { return less(a, b) ? a : b; }
};

struct alignas(16) Table {
  [[no_unique_address]] Sorter sorter;
};
static_assert(__is_empty(Sorter) && __is_aggregate(Sorter));
static_assert(__is_empty(Table) && __is_aggregate(Table));
static_assert(__is_trivially_constructible(Sorter));
static_assert(__is_trivially_constructible(Table));

using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  auto start = reinterpret_cast<Addr>(a);
  return static_cast<int>(reinterpret_cast<Addr>(b) - start);
}
''';

class Row {
  var s: Cpp.Sorter;
  var n: i32;
}

fn Run() {
  let s: Cpp.Sorter = {};
  Core.Print(s.Min(8, 3));
  var r: Row = {.s = {}, .n = 6};
  Core.Print(r.s.Min(4, 5) + r.n);
  var tables: array(Cpp.Table, 2) = ({}, {});
  Core.Print(tables[1].sorter.Min(9, 7));
  Core.Print(Cpp.Gap(&tables[0], &tables[1]));
}
