// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   6
//
// An assignment in a checked generic to a class that points to its own type
// doesn't keep a program from destroying an object of that class later.

import Core library "io";

class Node(T: Core.Copy) {
  var v: T;
  var next: Node(T)*;
}

fn Set[T: Core.Copy](p: Node(T)*, v: T) { *p = {.v = v, .next = p}; }

fn Run() {
  var storage: Core.MaybeUnformed(Node(i32));
  let p: Node(i32)* = &storage unsafe as Node(i32)*;
  *p = {.v = 5, .next = p};
  Core.Print(p->next->v);
  Set(p, 6 as i32);
  Core.Print(p->next->v);
}
