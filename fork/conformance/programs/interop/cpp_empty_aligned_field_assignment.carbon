// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
//
// A native assignment must reach the aligned field itself exactly once.
// Compare the containing Carbon class with the C++ layout and check
// both neighbors after assignment.

import Core library "io";
import Cpp inline '''c++
using Addr = __UINTPTR_TYPE__;
inline int assignments = 0;
inline Addr receiver = 0;
struct alignas(64) Pad {
  auto operator=(const Pad&) -> Pad& {
    ++assignments;
    receiver = reinterpret_cast<Addr>(this);
    return *this;
  }
};
static_assert(__is_empty(Pad) && __is_aggregate(Pad));
struct NativeRow {
  int first;
  Pad marker;
  int last;
};
inline int Matches(const void* _Nonnull first, const void* _Nonnull marker,
                   const void* _Nonnull last) {
  auto start = reinterpret_cast<Addr>(first);
  auto slot = reinterpret_cast<Addr>(marker);
  auto end = reinterpret_cast<Addr>(last);
  return start % alignof(NativeRow) == 0 && slot == receiver &&
         slot - start == __builtin_offsetof(NativeRow, marker) &&
         end - start == __builtin_offsetof(NativeRow, last);
}
inline int Count() { return assignments; }
''';

class Row {
  var first: i32;
  var marker: Cpp.Pad;
  var last: i32;
}

fn Run() {
  var row: Row = {.first = 17, .marker = {}, .last = 25};
  var source: Cpp.Pad = {};
  row.marker = source;
  Core.Print(Cpp.Count());
  Core.Print(Cpp.Matches(&row.first, &row.marker, &row.last));
  Core.Print(row.first);
  Core.Print(row.last);
}
