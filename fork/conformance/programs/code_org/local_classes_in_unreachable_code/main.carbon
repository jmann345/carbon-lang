// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   2
//   3
//   4
//   5
//   6
//
// Code after a `return` is not executed, but what it declares is still
// different from everything of the same name: in functions of one file, of two
// libraries, and of two implementation files of a library.

import Core library "io";
import library "a";
import library "b";
import library "shape";

fn Fifth() -> i32 {
  return 5;
  class Local {
    extend base: Shape;
    fn Get() -> i32 { return -1; }
  }
  var local: Local = {.base = {}};
  return local.Sides();
}

fn Sixth() -> i32 {
  return 6;
  base class Local {
    virtual fn F(unused self) {}
    virtual fn G(unused self) {}
    fn Get() -> i32 { return -2; }
  }
  var local: Local = {};
  local.F();
  return Local.Get();
}

fn Run() {
  Core.Print(First());
  Core.Print(Second());
  Core.Print(Third());
  Core.Print(Fourth());
  Core.Print(Fifth());
  Core.Print(Sixth());
}
