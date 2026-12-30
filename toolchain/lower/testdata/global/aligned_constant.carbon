// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
// INCLUDE-FILE: toolchain/testing/testdata/min_prelude/full.carbon
//
// AUTOUPDATE

// --- block.h

struct alignas(64) Block { int n; };
static_assert(sizeof(Block) == 64 && alignof(Block) == 64);
static_assert(!__is_empty(Block));

// --- aligned_constant.carbon

library "[[@TEST_NAME]]";

import Cpp library "block.h";

// The zero-length array preserves Block's alignment. No Block object
// needs to be constructed. Both integers still have live storage.

class Row {
  var first: i32;
  var boundary: array(Cpp.Block, 0);
  var last: i32;
}

alias Single = {.first = 17, .boundary = (), .last = 25} as Row;
alias Rows = ({.first = 5, .boundary = (), .last = 11},
              {.first = 7, .boundary = (), .last = 31}) as array(Row, 2);

// Pass the entire row by value before any field projection.
fn Sum(row: Row) -> i32 {
  return row.first + row.last;
}

fn Use() -> i32 {
  return Sum(Single);
}

// Keep both elements addressable even before optimization.
fn ReadAt(i: i32) -> i32 {
  return Rows[i].last;
}
