// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   8
//   20
//   30
//
// Main and the implementation file call the API's Read and Tag. Each
// calls back into a function declared in the API and defined in the impl.

import Core library "io";
import library "owner";

fn Run() {
  Core.Print(Make(5).(HasValue.Read)());
  Core.Print(typeof(Make(5)).(HasValue.Tag)());
  Core.Print(RoundTrip(7));
}
