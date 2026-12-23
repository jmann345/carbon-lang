// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   20
//   11
//   21
//   10
//   20
//   30
//   40
//   100
//   200
//   1
//   2
//
// Two libraries and this file have private variables of the same names. The ones
// of the libraries are other variables than those of this file, also where this
// file reaches them through an alias, a reference or a generic argument.

import Core library "io";
import library "a";
import library "b";

private var count: i32 = 1;
private var pair: (i32, i32) = (1, 2);

class Reader(P: i32*) {
  fn Get(unused self) -> i32 { return *P; }
}

fn Run() -> i32 {
  Core.Print(count_a);
  Core.Print(count_b);
  Core.Print(second_a);
  Core.Print(second_b);

  let reader_a: Reader(&count_a) = {};
  let reader_b: Reader(&count_b) = {};
  Core.Print(reader_a.Get());
  Core.Print(reader_b.Get());

  // Each of these reads converts the variable from `const i32`.
  Core.Print(limit_a);
  Core.Print(limit_b);

  // The libraries see what this file writes.
  count_a = 100;
  count_b = 200;
  Core.Print(CountA());
  Core.Print(CountB());
  Core.Print(count);
  Core.Print(pair.1);
  return 0;
}
