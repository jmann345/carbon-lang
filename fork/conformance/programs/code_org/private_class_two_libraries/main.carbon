// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   10
//   20
//   11
//   21
//   12
//   22
//   13
//   23
//   14
//   24
//   100
//   25
//
// Two libraries have a private class, a nested class, an interface and a derived
// class of the same names. This file has objects of the private classes, which
// the libraries return, and calls their methods and their impls.

import Core library "io";
import library "a";
import library "b";
import library "named";

fn Run() -> i32 {
  Core.Print(MakeA().Get());
  Core.Print(MakeB().Get());
  Core.Print(MakePartA().Get());
  Core.Print(MakePartB().Get());
  Core.Print(GetName(MakeA()));
  Core.Print(GetName(MakeB()));
  Core.Print(HiddenA());
  Core.Print(HiddenB());
  Core.Print(SidesA());
  Core.Print(SidesB());

  // The static member of one class, which this file names with an alias.
  ItemA.made = 100;
  Core.Print(MadeA());
  Core.Print(ItemB.made);
  return 0;
}
