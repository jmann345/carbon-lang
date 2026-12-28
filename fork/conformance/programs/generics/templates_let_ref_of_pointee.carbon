// Part of the Carbon Language project, under the Apache License v2.0 with LLVM
// Exceptions. See /LICENSE for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

// CONFORMANCE-BULLET: Generics: Integrated templates
// KNOWN-FAIL: COMPILE-FAIL in a template, `let ref r: C = *p;` stops the compiler if the type of `p` depends on a parameter
// EXPECT-EXIT: 0
// EXPECT-STDOUT:
//   2
//
// `r` names the object that `p` points to (docs/design/values.md, "Reference
// expressions"), in a template as in any other function.

import Core library "io";

class Counter { var n: i32; }

fn Increment[template T: type](p: T*) {
  let ref counter: Counter = *p;
  counter.n += 1;
}

fn Run() {
  var counter: Counter = {.n = 1};
  Increment(&counter);
  Core.Print(counter.n);
}
