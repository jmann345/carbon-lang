// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Implementation files
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   55
//   15
//   7
//   8
//
// Two implementation files of a library have the same declarations in functions
// with different names. The two classes are different ones, so the generic
// function of the API file has a specific for each, and so are the two lambdas.

import Core library "io";
import library "values";

fn Run() {
  Core.Print(ClassFirst());
  Core.Print(ClassSecond());
  Core.Print(LambdaFirst());
  Core.Print(LambdaSecond());
}
