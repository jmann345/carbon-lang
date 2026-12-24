// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// KNOWN-FAIL: LINK-FAIL the symbol of a function of an `impl` differs between files if an argument in it is an associated constant, or a facet type of interfaces from two libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//   3
//
// An `impl` in the library that declares `HasKey` can use that interface in an
// argument of a class from another library, and other files can call its
// functions.

import Core library "io";
import library "classes";
import library "keys";

fn Run() {
  Core.Print(Constant(HasKey.Key).(HasId.Id)());
  Core.Print(Wrap(HasElement & HasKey).(HasId.Id)());
}
