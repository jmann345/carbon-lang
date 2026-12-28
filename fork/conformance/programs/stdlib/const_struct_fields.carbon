// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   9
//   17

import Core library "io";

alias Row = {.child: {.key: i32, .value: i32}, .target: i32*};

fn Read(row: const Row) -> i32 { return row.child.value; }

fn Select(row: const Row*) -> const i32* { return &row->child.value; }

fn Store(row: const Row*) {
  // Const applies to the pointer field, not to the object it points at.
  let target: i32* = row->target;
  *target = 17;
}

fn Run() {
  var n: i32 = 0;
  var row: Row = {.child = {.key = 1, .value = 5}, .target = &n};
  Core.Print(Read(row));

  // A read-only reference still designates the original field.
  let p: const i32* = Select(&row);
  row.child.value = 9;
  Core.Print(*p);

  Store(&row);
  Core.Print(n);
}
