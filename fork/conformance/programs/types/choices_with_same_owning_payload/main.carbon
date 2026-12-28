// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Type system: Sum types (discriminated unions)
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   -21
//   -1
//   -11
//   6
//   -22
//   -2
//   -12
//   7
//   -23
//   -3
//   -13
//
// Three choices own the same class, one of them from another library. Each copy
// is destroyed once (docs/design/ownership.md, rule 7).

import Core library "io";
import library "resource";

choice First { Some(r: Resource), None }
choice Second { Some(r: Resource), None }

fn UseFirst() {
  var a: First = First.Some({.n = 1});
  var unused b: First = a;
  Core.Print(5);
}

fn UseSecond() {
  var a: Second = Second.Some({.n = 2});
  var unused b: Second = a;
  Core.Print(6);
}

fn UseImported() {
  var a: Imported = Imported.Some({.n = 3});
  var unused b: Imported = a;
  Core.Print(7);
}

fn Run() {
  UseFirst();
  UseSecond();
  UseImported();
}
