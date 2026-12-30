// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Control flow: matching — good switch equivalents
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   9
//   9
//   7
//
// Probe the existing converted-payload behavior. Widening needs an
// i64 object. The inner var spelling explicitly gives the converted
// field its own storage. Neither write may change the i32 in box.

import Core library "io";

choice Box { Entry(value: i32), Missing }

impl Box as Core.Copy {
  fn Op(unused self) -> Box {
    Core.Print(79);
    return Box.Entry(40);
  }
}

fn Run() {
  var box: Box = Box.Entry(7);
  if (var .Entry(n: i64) = box) {
    n += 2;
    Core.Print(n as i32);
  }
  if (let .Entry(var m: i64) = box) {
    m += 2;
    Core.Print(m as i32);
  }
  if (let .Entry(original: i32) = box) { Core.Print(original); }
}
