// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   7
//   5
//
// `Shape` holds an object of a class in the nested namespace `NS.Inner` of this
// package, which only the library "owner" declares. This file imports "shape"
// and not "owner", and still destroys and uses those objects.

library "main";
import Core library "io";
import library "shape";
fn Run() -> i32 {
  var s: Shape = Make(5);
  Core.Print(Twice(s));
  Core.Print(Boxed(7).Get());
  return 0;
}
