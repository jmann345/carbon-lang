// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// KNOWN-FAIL: COMPILE-FAIL a choice alternative cannot carry a pointer to the choice
// EXPECT-EXIT: 42
//
// A linked list is a choice that holds a pointer to itself. An alternative has
// the parameter syntax of a function (docs/design/sum_types.md, "`choice`
// declarations"), and a name is visible, though incomplete, in its own
// definition (docs/design/README.md, "Declarations, Definitions, and Scopes").

choice List { Nil, Cons(head: i32, tail: List*) }

fn Sum(list: List) -> i32 {
  if (let .Cons(head: i32, tail: List*) = list) { return head + Sum(*tail); }
  return 0;
}

fn Run() -> i32 {
  var end: List = List.Nil;
  var last: List = List.Cons(2, &end);
  return Sum(List.Cons(40, &last));
}
