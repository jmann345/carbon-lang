// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: LINK-FAIL the order of the interfaces in a facet type is that of their import, and so is the name of an impl that has one as an argument
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   4
//
// The type parameter of a class in another library has two interfaces. This file
// uses the second one before the class.

import Core library "io";
import library "a";

class Y {}
impl Y as B {}

fn Run() {
  Core.Print(Wrap(X).(HasId.Id)());
}
