// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// COMPILE-ARGS: --share-cpp-ast
// KNOWN-FAIL: COMPILE-FAIL the compiler recurses without end when a file completes the C++ class of a Carbon class of another library, and a field of C++ asks about that class
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   0
//   7
//   8
//
// `Owner` closes its object if the class has a `Close`. `Node` has one, whichever
// file asks.

import Core library "io";
import library "node";

fn Use() {
  var node: Node = MakeNode(7);
  var owner: Node = MakeOwner(&node);
  Core.Print(owner.id);
}

fn Run() {
  Use();
  Core.Print(8);
}
