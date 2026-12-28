// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   104
//
// Payload's Copy proves that Dup can copy Tagged(T) for every T. When T is
// known, Tagged(bool) inherits that operation and Tagged(i32) uses its own.

import Core library "io";
import library "tagged";

fn Dup[T: type](x: Tagged(T)) -> Tagged(T) {
  return x.(Core.Copy.Op)();
}

fn Run() {
  let p: Payload = {.n = 4};
  Core.Print((Dup(p as Tagged(bool)) as Payload).n);
  Core.Print((Dup(p as Tagged(i32)) as Payload).n);
}
