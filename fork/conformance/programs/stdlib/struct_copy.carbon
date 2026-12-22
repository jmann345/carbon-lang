// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Stdlib: tuple/array library parts
// KNOWN-FAIL: COMPILE-FAIL a struct type does not satisfy `Core.Copy`
// EXPECT-EXIT: 42
//
// A struct value whose fields can be copied can itself be copied, so a
// `Core.Optional` holds one: the operations of a struct type are those of its
// fields' types (docs/design/classes.md, "Operations performed field-wise").

fn Area(size: Core.Optional({.width: i32, .height: i32})) -> i32 {
  return size.Get().width * size.Get().height;
}

fn Run() -> i32 {
  let size: {.width: i32, .height: i32} = {.width = 6, .height = 7};
  return Area(Core.Optional({.width: i32, .height: i32}).Some(size));
}
