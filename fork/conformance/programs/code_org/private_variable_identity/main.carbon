// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   19
//   37
//   31
//   31
//   37
//   90
//
// Each pointer argument selects a different Reader. Each const view,
// mutable alias and call back into the owner must see one object.

import Core library "io";
import library "b";
import library "a";

private var count: i32 = 90;

class Reader(P: i32*) {
  fn Get(unused self) -> i32 { return *P; }
}

fn Run() -> i32 {
  let a: Reader(&count_a) = {};
  let b: Reader(&count_b) = {};
  Core.Print(a.Get());
  Core.Print(b.Get());
  count_a = 31;
  count_b = 37;
  Core.Print(view_b);
  Core.Print(view_a);
  Core.Print(ReadA());
  Core.Print(ReadB());
  Core.Print(count);
  return 0;
}
