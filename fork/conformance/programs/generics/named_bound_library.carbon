// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 42

let generic Width: i32 = 2;

fn Sum(p: Core.Array(i32, Width)*) -> i32 {
  return (*p)[0] + (*p)[1];
}

fn Run() -> i32 {
  let generic Count: i32 = 2;
  var row: array(i32, Count) = (19, 23);
  return Sum(&row);
}
