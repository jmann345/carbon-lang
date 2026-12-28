// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   17
//   21
//   21
//   2
//
// Direct and indirect references reach the same tuple element in the
// library. A private tuple in this file has the same name and type.

import Core library "io";
import library "relay";
import library "owner";

private var pair: (i32, i32) = (1, 2);

fn Run() {
  Core.Print(via_relay);
  via_relay = 17;
  Core.Print(second);
  second = 21;
  Core.Print(via_relay);
  Core.Print(ReadSecond());
  Core.Print(pair.1);
}
