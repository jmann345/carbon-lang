// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "objects";

class C {
  var id: i32;
  var other: i64;
}

fn MakeC(id: i32) -> C { return {.id = id, .other = 100}; }

let alone: C = MakeC(1);
let pair: (C, i32) = (MakeC(1), 2);
let numbers: ((i32, i32), i32) = ((alone.id, 2), 3);
let constant: ((i32, C), i32) = ((1, {.id = 2, .other = 100}), 3);
let element: C = pair.0;

class Scope {
  let one: (C,) = (MakeC(1),);
}

// Is lowered in the file that calls it.
fn SumOfPair(generic T: type) -> i32 { return pair.0.id + pair.1; }
