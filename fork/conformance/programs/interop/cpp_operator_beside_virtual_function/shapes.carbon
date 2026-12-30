// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

library "shapes";

import Cpp inline '''c++
struct Num { int n; };
''';

base class Shape {
  virtual fn Area(self) -> i32 { return self.v; }
  var v: i32;
}

base class Node {
  virtual fn Add(self, n: Cpp.Num) -> i32 { return self.v + n.n; }
  var v: i32;
}

fn ValueOf(node: Node*) -> i32 { return node->v; }
