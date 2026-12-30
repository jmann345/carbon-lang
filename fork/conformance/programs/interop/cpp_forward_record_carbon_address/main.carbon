// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   37
//
// Carbon owns the variable. A returned pointer and the imported address
// refer to it even though this file has only a forward declaration.

import Core library "io";
import Cpp inline '''c++
struct Record;
''';
import library "owner";

fn Forward(p: Cpp.Record*) -> Cpp.Record* { return p; }

fn Run() {
  Core.Print(Read(Forward(Original())));
  Core.Print(Read(Forward(Address)));
}
