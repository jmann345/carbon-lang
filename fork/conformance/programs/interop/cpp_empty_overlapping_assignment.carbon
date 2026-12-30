// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   37
//   91
//
// A defaulted constructor and a zero-width bit-field leave Tag empty.
// Holder occupies 16 bytes as a complete object. As an overlapping member
// it shares the integer's address and assignment must preserve that integer.

import Core library "io";
import Cpp inline '''c++
struct alignas(16) Tag {
  unsigned : 0;
  Tag() = default;
};
struct Holder {
  [[no_unique_address]] Tag tag;
};
struct Row {
  int value;
  [[no_unique_address]] Holder holder;
};
static_assert(__is_empty(Tag) && !__is_aggregate(Tag));
static_assert(__is_empty(Holder) && __is_aggregate(Holder));
static_assert(__is_trivially_constructible(Holder) && sizeof(Holder) == 16);
static_assert(__builtin_offsetof(Row, holder) ==
              __builtin_offsetof(Row, value));

inline Row MakeRow() { return {37, {}}; }
inline int Same(const void* _Nonnull a, const void* _Nonnull b) {
  return a == b;
}
''';

fn Reset(p: Cpp.Holder*) {
  *p = ({} as Cpp.Holder);
}

fn Run() {
  var row: Cpp.Row = Cpp.MakeRow();
  var source: Cpp.Holder = {};
  Core.Print(Cpp.Same(&row.value, &row.holder));
  row.holder = source;
  Core.Print(row.value);
  row.value = 91;
  Reset(&row.holder);
  Core.Print(row.value);
}
