// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — importing C++ types / exporting Carbon types
// KNOWN-FAIL: OUTPUT-MISMATCH C++ passes the bytes of an object in registers although its class has a `Core.Copy`
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   1
//   1
//
// An object that knows its own address stays where it is when C++ gets it as a
// result or passes it as a parameter. Its class has a `Core.Copy`, so copying its
// bytes is not enough, as for a C++ class with a copy constructor.

import Core library "io";
import Cpp;

class Node {
  fn Make() -> Self {
    returned var node: Node = {.address = Core.Optional(Node*).None()};
    node.address = Core.Optional(Node*).Some(&node);
    return var;
  }
  impl as Core.Copy { fn Op(unused self) -> Self { return Make(); } }
  var address: Core.Optional(Node*);
}

fn IsInPlace(node: Node*) -> i32 {
  return if node->address.Get() == node then 1 else 0;
}

inline Cpp '''c++
int GetResult() {
  Carbon::Node node = Carbon::Node::Make();
  return Carbon::IsInPlace(&node);
}
int Take(Carbon::Node node) { return Carbon::IsInPlace(&node); }
int PassParameter() { return Take(Carbon::Node::Make()); }
''';

fn Run() -> i32 {
  var node: Node = Node.Make();
  Core.Print(IsInPlace(&node));
  Core.Print(Cpp.GetResult());
  Core.Print(Cpp.PassParameter());
  return 0;
}
