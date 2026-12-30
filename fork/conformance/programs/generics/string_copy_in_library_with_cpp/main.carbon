// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Checked generics
// EXPECT-EXIT: 0
//
// Scan copies a string view into a field when instantiated in this file.
// That copy and the callback both use only Carbon types. The client needs
// no C++ import for the other functions in the same library.

import TextInput library "scan";

class Counter {
  var remaining: i64;

  impl as TextInput.Handler {
    fn Handle(ref self, bytes: str, offset: i64) {
      self.remaining = bytes.Size() - offset;
    }
  }
}

fn Run() -> i32 {
  var counter: Counter = {.remaining = -1};
  TextInput.Scan("hello", &counter);
  return if counter.remaining == 5 then 0 else 1;
}
