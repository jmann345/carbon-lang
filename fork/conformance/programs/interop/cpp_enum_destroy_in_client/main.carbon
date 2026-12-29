// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH with a shared C++ syntax tree the client misses the library's destructor for its local enum
// COMPILE-ARGS: --share-cpp-ast
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   10
//   7
//   20
//
// Both files use the same native declaration. The library supplies a
// destructor and uses it for its own local. The client loses that operation
// for an identical local. Ownership of a native name is open in F-052.

import Core library "io";
import Cpp;
import library "tokens";

fn InClient() {
  var unused token: Token = Sample;
}

fn Run() {
  InLibrary();
  Core.Print(10);
  InClient();
  Core.Print(20);
}
