// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH a field of an empty C++ class loses its size and alignment
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   16
//   32
//   48
//
// An ordinary member has no empty-base or no_unique_address exemption.
// Its alignment puts it at 16, its extent puts last at 32, and the
// alignment of the enclosing class rounds its 33 occupied bytes up to 48.

import Core library "io";
import Cpp inline '''c++
struct alignas(16) Block {};
static_assert(sizeof(Block) == 16 && alignof(Block) == 16);
using Addr = __UINTPTR_TYPE__;
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}
''';

class Row {
  var first: u8;
  var marker: Cpp.Block;
  var last: u8;
}

fn Run() {
  var rows: array(Row, 2) = (
      {.first = 1, .marker = {}, .last = 2},
      {.first = 3, .marker = {}, .last = 4});
  Core.Print(Cpp.Gap(&rows[0].first, &rows[0].marker));
  Core.Print(Cpp.Gap(&rows[0].first, &rows[0].last));
  Core.Print(Cpp.Gap(&rows[0].first, &rows[1].first));
}
