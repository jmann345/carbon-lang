// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   33
//   22
//
// Looking up Hidden here would select the local Id for both imported types.

import Core library "io";
import library "base";
import library "b";
import library "a";

private fn Hidden() {}

impl Wrap(typeof(Hidden)) as HasId {
  fn Id() -> i32 { return 33; }
}

fn Run() {
  Core.Print(typeof(MakeA()).(HasId.Id)());
  Core.Print(Wrap(typeof(Hidden)).(HasId.Id)());
  Core.Print(typeof(MakeB()).(HasId.Id)());
}
