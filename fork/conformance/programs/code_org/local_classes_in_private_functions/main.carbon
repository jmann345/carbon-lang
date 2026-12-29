// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   1
//   2
//
// Two implementation files of a library each have private functions with the same
// names, and only the types that these return are used. Only its own file can use
// a private function, so the classes in them are four different ones, and each has
// its own virtual functions.

import Core library "io";
import library "lib";

fn Run() {
  Core.Print(FromGeneric1());
  Core.Print(FromGeneric2());
  Core.Print(FromMusteval1());
  Core.Print(FromMusteval2());
}
