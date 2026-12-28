// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   21
//   11
//   22
//
// The first two default functions differ by the library owning Token.
// The two from b differ only by the interface's type argument.

import Core library "io";
import library "base";
import library "a";
import library "b";

fn Run() {
  Core.Print(typeof(MakeB()).(HasId.Id)());
  Core.Print(typeof(MakeA()).(HasId.Id)());
  Core.Print(typeof(MakeOtherB()).(HasId.Id)());
}
