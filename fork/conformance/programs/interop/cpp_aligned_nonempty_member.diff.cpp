// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

#include <cstddef>
#include <cstdint>
#include <cstdio>

struct alignas(64) Block {
  int tag;
};
static_assert(sizeof(Block) == 64 && alignof(Block) == 64);
static_assert(!__is_empty(Block));
inline Block MakeBlock(int n) { return {n}; }
static const void* volatile observed;
static auto Remainder(const void* p) -> int {
  observed = p;
  return static_cast<int>(reinterpret_cast<std::uintptr_t>(observed) %
                          alignof(Block));
}

struct Row {
  unsigned char first;
  Block blocks[2];
  unsigned char last;
};
static Row rows[2] = {{1, {MakeBlock(2), MakeBlock(3)}, 4},
                      {5, {MakeBlock(6), MakeBlock(7)}, 8}};

auto main() -> int {
  Row row{1, {MakeBlock(2), MakeBlock(3)}, 4};
  std::printf("%zu\n%zu\n%zu\n%zu\n", offsetof(Row, blocks),
              offsetof(Row, blocks) + sizeof(Block), offsetof(Row, last),
              sizeof(Row));
  std::printf("%d\n", Remainder(&rows[0].blocks[0]));
  std::printf("%d\n", Remainder(&row.blocks[0]));
}
