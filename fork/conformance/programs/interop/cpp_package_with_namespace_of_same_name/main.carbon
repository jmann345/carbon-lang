// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   N6Carbon1Q5FirstE
//   N6Carbon1Q6SecondE
//   123
//   N6Carbon1Q5FirstE
//   N6Carbon1Q6SecondE
//   123
//
// A package can have a namespace with its own name. A class of the package has the
// same name in C++ in each file of the package, also if the file only imports the
// class through another library.

import Q library "direct";
import Q library "indirect";

fn Run() {
  Q.ReadInDirect();
  Q.ReadInIndirect();
}
