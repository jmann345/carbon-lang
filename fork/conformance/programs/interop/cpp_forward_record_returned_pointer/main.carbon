// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//
// The client forwards a pointer to an incomplete type. Only the library
// names the C++ variable and reads its field.

import Core library "io";
import Cpp inline '''c++
struct Record;
''';
import library "owner";

fn Forward(p: Cpp.Record*) -> Cpp.Record* { return p; }

fn Run() {
  Core.Print(Read(Forward(Original())));
}
