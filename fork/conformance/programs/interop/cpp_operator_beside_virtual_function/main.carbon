// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: C++ interop — exporting Carbon operator overloads into C++
// COMPILE-ARGS: --clang-arg=-std=c++20
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   20
//   5
//   2
//
// Two operands or results are classes with a virtual function, one of which
// takes a `Num`. The library "without_num" doesn't declare `Num`. It doesn't
// need it, because C++ doesn't look into `Node` for a pointer to it.

import Core library "io";
import library "shapes";
import library "list";
import library "without_num";

fn Run() -> i32 {
  var node: Node = {.v = 5};
  var list: List = {.v = 10, .head = &node};
  Core.Print(AddTwoLists(&list));
  Core.Print(AddOneToList(&list));
  Core.Print(CountOperators());
  return 0;
}
