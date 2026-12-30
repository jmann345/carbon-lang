// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   101
//   -1
//   90
//   2
//   102
//   -2
//   90
//
// Both arms call the same imported function. The first is checked in
// the template definition. The other is resolved in the specific. Only
// the chosen arm makes an object, and its cleanup follows Show.

import Core library "io";
import library "factory";

fn Pick[template T: type](unused maker: T, test: bool) {
  Show(if test then Factory.Make(1) else T.Make(2));
  Core.Print(90);
}

fn Run() {
  let maker: Factory = {};
  Pick(maker, true);
  Pick(maker, false);
}
