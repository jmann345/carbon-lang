// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Project: toolchain implements most 0.1 language features incl. C++ interop without undermining evaluation
// KNOWN-FAIL: COMPILE-FAIL `auto` as the type of a local is not implemented
// EXPECT-EXIT: 5
//
// `auto` as the type of a `let` or a `var` takes the type of the initializer:
// `y` is an `i64` and `z` is a `bool` (docs/design/README.md, "`auto`", whose
// example this is).

fn Run() -> i32 {
  var x: i64 = 2;
  let y: auto = x + 3;
  var z: auto = (y > 1);
  if (z) { return y as i32; }
  return 0;
}
