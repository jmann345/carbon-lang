// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Code organization: Importing
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   1
//   12
//   123
//   123
//   11
//   3
//   3
//   12
//   121
//   1121
//
// A file uses the `let`s at file scope and in a class of another file, whose
// values refer to objects that the other file creates. `objects` initializes its
// `let`s first, then `views`, which uses them, and then this file: that is the
// order in which the files are linked.

import Core library "io";
import library "views";

let last: ((C, i32), (C, i32)) = (nested.0, (nested.1, 1000));

fn Run() -> i32 {
  Core.Print(alone.id);
  Core.Print(pair.0.id * 10 + pair.1);
  Core.Print(numbers.0.0 * 100 + numbers.0.1 * 10 + numbers.1);
  Core.Print(constant.0.0 * 100 + constant.0.1.id * 10 + constant.1);
  Core.Print(element.id * 10 + Scope.one.0.id);
  Core.Print(SumOfPair(i32));
  Core.Print(SumOfPair(C));
  Core.Print(whole.0.id * 10 + whole.1);
  Core.Print(nested.0.0.id * 100 + nested.0.1 * 10 + nested.1.id);
  Core.Print(last.1.1 + last.0.0.id * 100 + last.0.1 * 10 + last.1.0.id);
  return 0;
}
