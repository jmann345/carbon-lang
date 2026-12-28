// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: generic functions and types
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   5
//   6
//   7
//   8
//   9
//   10
//   11
//   12
//   13
//
// Members of the same name in two classes or two impls are different arguments
// of a generic, and each file gives an impl for one of them the same name.

import Core library "io";
import library "owner";

fn Run() {
  Core.Print(Wrap(typeof(Left.F)).(HasId.Id)());
  Core.Print(Wrap(typeof(Right.F)).(HasId.Id)());
  Core.Print(Wrap(typeof(Left.K.F)).(HasId.Id)());
  Core.Print(Wrap(typeof(Right.K.F)).(HasId.Id)());
  Core.Print(Wrap(Left.I).(HasId.Id)());
  Core.Print(Wrap(Right.I).(HasId.Id)());
  Core.Print(Wrap(Left.C).(HasId.Id)());
  Core.Print(Wrap(Right.C).(HasId.Id)());
  Core.Print(Wrap(typeof(X.(Left.I.F))).(HasId.Id)());
  Core.Print(Wrap(typeof(X.(Right.I.F))).(HasId.Id)());
  Core.Print(Wrap(typeof(Y(i32).(J.F))).(HasId.Id)());
  Core.Print(Wrap(typeof(Left.(J.F))).(HasId.Id)());
  Core.Print(Wrap(typeof(Right.(J.F))).(HasId.Id)());
}
