// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Libraries
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   3
//   11
//
// Each library returns its own private Worker as the type argument of
// one public class. Read must recover that argument through Holder.

import Core library "io";
import library "holder";
import library "a";
import library "b";

fn Read[template T: type](box: Holder(T)) -> i32 {
  return box.item.value;
}

fn Run() {
  Core.Print(Read(MakeB()));
  Core.Print(Read(MakeA()));
}
