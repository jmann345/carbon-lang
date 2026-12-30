// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   1
//   -8
//   2
//   1
//   -8
//   3
//   -8
//   4
//
// The library defining Checked has no import of the pointer's owner.
// Its first call needs no cleanup. Its second call must destroy the
// result of Relay between Take and the next statement. Compare a direct
// call and a discarded result in the file that imports both libraries.

import Core library "io";
import library "owner";
import library "relay";

fn Run() {
  var plain: bool = true;
  var item: Watched(i32) = {.id = 8};
  Checked(&plain);
  Checked(&item);
  Take(Relay(&item));
  Core.Print(3);
  Relay(&item);
  Core.Print(4);
}
