// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: User-defined types (classes)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   101
//   -1
//   90
//   4
//   104
//   -4
//   90
//   5
//   105
//   90
//   -5
//   91
//
// The selected adapter outlives Show in either file. A let keeps the
// selected object until the binding's scope ends, after marker 90.

import Core library "io";
import library "tokens";

fn InClient(test: bool) {
  Show(if test then Make(3) else Make(4));
  Core.Print(90);
}

fn Bind(test: bool) {
  let item: Token = if test then Make(5) else Make(6);
  Show(item);
  Core.Print(90);
}

fn Run() {
  InLibrary(true);
  InClient(false);
  Bind(true);
  Core.Print(91);
}
