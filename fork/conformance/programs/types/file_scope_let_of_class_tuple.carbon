// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// KNOWN-FAIL: RUN-FAIL the class in a tuple or struct that a `let` at file scope names is garbage, or reading it crashes
// EXPECT-EXIT: 0
//
// A `let` at file scope names a value for the whole run of the program, also one
// of a tuple or struct with a class that a function makes. The exit code says
// which value is wrong.

class C { var id: i32; var padding: i64; }

fn MakeC(id: i32) -> C { return {.id = id, .padding = 1}; }

let alone: C = MakeC(1);
let pair: (C, i32) = (MakeC(2), 3);
let named: {.c: C, .n: i32} = {.c = MakeC(4), .n = 5};

fn Run() -> i32 {
  if (alone.id != 1) { return 1; }
  if (pair.1 != 3) { return 3; }
  if (named.n != 5) { return 5; }
  if (pair.0.id != 2) { return 2; }
  if (named.c.id != 4) { return 4; }
  return 0;
}
