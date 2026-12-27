// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   5
//   12
//   12
//   42
//   42
//
// The importer and both implementation files read or write one API object.

import Core library "io";
import library "state";

fn Run() {
  Core.Print(tally);
  Core.Print(Increase(7));
  Core.Print(ReadTally());
  tally = 40;
  Core.Print(Increase(2));
  Core.Print(ReadTally());
}
