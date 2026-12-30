// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   41
//   19
//
// The client has its own file-local variable of the same name.
// Writing through Shared must only change the variable in the library.

import Core library "io";
import Cpp inline '''c++
static int item = 19;
''';
import library "owner";

fn Run() {
  Core.Print(Shared);
  Shared = 41;
  Core.Print(ReadInOwner());
  Core.Print(Cpp.item);
}
