// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   11
//   22
//   33
//   44
//
// The default operation for this array leaves it unformed. Assign each
// whole array before reading any element, then check that the two class
// types have independent storage.

import Core library "io";

class Holder(T: type) { static var row: array(i32, 2); }

fn Run() {
  Holder(i32).row = (11, 22);
  Holder(i64).row = (33, 44);
  Core.Print(Holder(i32).row[0]);
  Core.Print(Holder(i32).row[1]);
  Core.Print(Holder(i64).row[0]);
  Core.Print(Holder(i64).row[1]);
}
