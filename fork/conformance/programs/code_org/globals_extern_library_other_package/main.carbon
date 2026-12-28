// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// CARBON-BUILD: decoy.carbon owner.carbon user.carbon main.carbon
// COMPILE-ARGS: --optimize=none
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   7
//
// `user` and `owner` of package `P` use each other and keep their order (F-079).
// The library `owner` of the main package only uses `user`, so it comes after both.

import Core library "io";
import P library "user";
import library "owner";

fn Run() {
  Core.Print(P.GetValue());
  Core.Print(GetDecoy());
}
