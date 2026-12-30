// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   41
//   19
//   23
//
// Only Carbon storage crosses the library boundary. Both C++ variables
// are accessed directly in the file that declares them.

import Core library "io";
import Cpp inline '''c++
static int item = 18;
inline thread_local int per_thread = 22;
''';
import library "owner";

fn Run() {
  Core.Print(Shared);
  Shared = 41;
  Core.Print(ReadInOwner());
  Cpp.item += 1;
  Cpp.per_thread += 1;
  Core.Print(Cpp.item);
  Core.Print(Cpp.per_thread);
}
