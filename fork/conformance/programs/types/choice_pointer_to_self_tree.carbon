// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   7
//   2
//   3
//
// Choices that point to themselves: a binary tree with two pointers, a generic
// list whose tail is a pointer to the same specific, and a pointer inside a
// tuple payload (docs/design/sum_types.md, "`choice` declarations").

import Core library "io";

choice Tree { Leaf(v: i32), Node(l: Tree*, r: Tree*) }

fn Sum(t: Tree) -> i32 {
  match (t) {
    case .Leaf(v: i32) => { return v; }
    case .Node(l: Tree*, r: Tree*) => { return Sum(*l) + Sum(*r); }
  }
  return -1;
}

choice L(T: type) { Nil, Cons(head: T, tail: L(T)*) }

fn Len[T: Core.Copy](l: L(T)) -> i32 {
  match (l) {
    case .Nil => { return 0; }
    case .Cons(_: T, tail: L(T)*) => { return 1 + Len(*tail); }
  }
  return -1;
}

choice P { A(p: (P*, i32)), B }

fn Run() -> i32 {
  var a: Tree = Tree.Leaf(1);
  var b: Tree = Tree.Leaf(2);
  var c: Tree = Tree.Node(&a, &b);
  var d: Tree = Tree.Leaf(4);
  Core.Print(Sum(Tree.Node(&c, &d)));
  var n: L(i32) = L(i32).Nil;
  var x: L(i32) = L(i32).Cons(5, &n);
  Core.Print(Len(L(i32).Cons(6, &x)));
  var pb: P = P.B;
  let pa: P = P.A((&pb, 3));
  match (pa) {
    case .A(p: (P*, i32)) => { Core.Print(p.1); }
    case .B => {}
  }
  return 0;
}
