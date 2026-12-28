// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   52
//   41
//
// Both Hidden constraints arrive through one relay. They require different
// interfaces and give different specializations of the same public Wrap.

import Core library "io";
import library "base";
import library "relay";

fn Run() {
  Core.Print(typeof(GetB()).(HasId.Id)());
  Core.Print(typeof(GetA()).(HasId.Id)());
}
