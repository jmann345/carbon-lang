// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   37
//   41
//
// The client has a C++ import and uses a plain alias for a C++ integer.
// The library observes the write through the original name.

import Core library "io";
import Cpp;
import library "owner";

fn Run() {
  Core.Print(Shared);
  Shared = 41;
  Core.Print(ReadInOwner());
}
