// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   3
//
// The two Tag classes belong to different class scopes in one library.
// Reusing either Read specialization reads the other object's spare field.

import Core library "io";

class Left {
  class Tag { var value: i32; var spare: i32; }
}
class Right {
  class Tag { var spare: i32; var value: i32; }
}

fn Read[template T: type](x: T) -> i32 { return x.value; }

fn Run() {
  var left: Left.Tag = {.value = 11, .spare = 98};
  var right: Right.Tag = {.spare = 97, .value = 3};
  Core.Print(Read(left));
  Core.Print(Read(right));
}
