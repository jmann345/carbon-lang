// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   77
//   89
//
// The client supplies the impl. Its associated constant takes the
// address from the library's default and still names the same variable.

import Core library "io";
import library "lib";

class Target {}
impl Target as HasAddress {}

fn Run() {
  let p: i32* = Target.(HasAddress.Address);
  Core.Print(*p);
  *p = 89;
  Core.Print(Read());
}
