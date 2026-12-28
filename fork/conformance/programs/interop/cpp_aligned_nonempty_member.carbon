// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   64
//   128
//   192
//   256
//   0
//   0
//
// Check the array's offsets independently from its absolute address.
// Both the file-scope and local rows contain the same aligned member.

import Core library "io";
import Cpp inline '''c++
struct alignas(64) Block { int tag; };
static_assert(sizeof(Block) == 64 && alignof(Block) == 64);
static_assert(!__is_empty(Block));
inline Block MakeBlock(int n) { return {n}; }
using Addr = __UINTPTR_TYPE__;
static const void* volatile observed;
inline void Pin(const void* _Nonnull p) { observed = p; }
inline int Remainder(const void* _Nonnull p) {
  Pin(p);
  return static_cast<int>(reinterpret_cast<Addr>(observed) % alignof(Block));
}
inline int Gap(const void* _Nonnull a, const void* _Nonnull b) {
  return static_cast<int>(reinterpret_cast<Addr>(b) - reinterpret_cast<Addr>(a));
}
''';

class Row {
  var first: u8;
  var blocks: array(Cpp.Block, 2);
  var last: u8;
}

var rows: array(Row, 2) = (
    {.first = 1, .blocks = (Cpp.MakeBlock(2), Cpp.MakeBlock(3)), .last = 4},
    {.first = 5, .blocks = (Cpp.MakeBlock(6), Cpp.MakeBlock(7)), .last = 8});

fn Run() {
  var row: Row =
      {.first = 1, .blocks = (Cpp.MakeBlock(2), Cpp.MakeBlock(3)), .last = 4};
  Core.Print(Cpp.Gap(&rows[0].first, &rows[0].blocks[0]));
  Core.Print(Cpp.Gap(&rows[0].first, &rows[0].blocks[1]));
  Core.Print(Cpp.Gap(&rows[0].first, &rows[0].last));
  Core.Print(Cpp.Gap(&rows[0].first, &rows[1].first));
  Core.Print(Cpp.Remainder(&rows[0].blocks[0]));
  Core.Print(Cpp.Remainder(&row.blocks[0]));
}
